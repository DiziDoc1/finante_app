import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';

/// Un cuvânt extras din PDF, cu poziția lui pe pagină.
class PdfWord {
  final int page;
  final double left;
  final double top;
  final double right;
  final String text;
  const PdfWord(this.page, this.left, this.top, this.right, this.text);

  @override
  String toString() => 'p$page(${left.toStringAsFixed(0)},'
      '${top.toStringAsFixed(0)}) $text';
}

/// O tranzacție citită din extras.
class StatementTxn {
  final DateTime date;
  final DateTime processedAt;
  final String description;
  final String merchant;

  /// Suma semnată în valuta contului (negativ = ieșire).
  final double amount;
  final double originalAmount;
  final String originalCurrency;
  final double? balanceAfter;

  /// 'account' (operațiuni de cont: transferuri, credite) sau 'card'.
  final String section;
  final String? cardLast4;

  /// Al câtelea rând identic (dată, sumă, descriere, sold) din același
  /// extras: două transferuri reale de câte 200 lei în aceeași zi nu sunt
  /// dubluri.
  final int occurrence;

  const StatementTxn({
    this.occurrence = 1,
    required this.date,
    required this.processedAt,
    required this.description,
    required this.merchant,
    required this.amount,
    required this.originalAmount,
    required this.originalCurrency,
    required this.balanceAfter,
    required this.section,
    required this.cardLast4,
  });

  /// Amprentă stabilă: același rând din două extrase (ex. re-import sau
  /// perioade suprapuse) produce același hash.
  String get hash {
    final key = [
      'maib',
      date.toIso8601String().substring(0, 10),
      processedAt.toIso8601String().substring(0, 10),
      amount.toStringAsFixed(2),
      originalAmount.toStringAsFixed(2),
      originalCurrency,
      matchForm(description),
      balanceAfter?.toStringAsFixed(2) ?? '',
      // Doar de la al doilea rând identic, ca amprentele vechi să rămână la fel.
      if (occurrence > 1) '#$occurrence',
    ].join('|');
    return sha1.convert(utf8.encode(key)).toString();
  }

  StatementTxn withOccurrence(int n) => StatementTxn(
        occurrence: n,
        date: date,
        processedAt: processedAt,
        description: description,
        merchant: merchant,
        amount: amount,
        originalAmount: originalAmount,
        originalCurrency: originalCurrency,
        balanceAfter: balanceAfter,
        section: section,
        cardLast4: cardLast4,
      );

  @override
  String toString() =>
      '${date.toIso8601String().substring(0, 10)} $merchant $amount '
      '($originalAmount $originalCurrency) [$section]';
}

class ParsedStatement {
  final String bank;
  final String? accountNumber;
  final String accountCurrency;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final List<StatementTxn> transactions;
  final List<String> warnings;

  const ParsedStatement({
    required this.bank,
    required this.accountNumber,
    required this.accountCurrency,
    required this.periodStart,
    required this.periodEnd,
    required this.transactions,
    required this.warnings,
  });
}

class StatementFormatException implements Exception {
  final String message;
  StatementFormatException(this.message);
  @override
  String toString() => message;
}

/// Parser pentru „EXTRAS DE CONT” generat din aplicația maib.
///
/// Tabelul are coloanele: Data tranzacției | Data procesării | Descrierea
/// operațiunii | Suma în valuta tranzacției | ieșiri | intrări | comision |
/// sold după tranzacție. Descrierea poate avea mai multe rânduri, iar
/// tabelul are două secțiuni: „#Cont” (operațiuni de cont) și „#Cardul”.
class MaibStatementParser {
  static final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _money = RegExp(r'-?\d{1,3}(?: \d{3})*\.\d{2}');
  static final _amountWithCurrency =
      RegExp(r'^(-?\d{1,3}(?: \d{3})*\.\d{2})\s*([A-Z]{3})\b\s*(.*)$');

  static bool looksLikeMaib(String fullText) {
    final t = stripDiacritics(fullText).toUpperCase();
    return t.contains('EXTRAS DE CONT') &&
        (t.contains('MAIB') || t.contains('AGRNMD2X'));
  }

  ParsedStatement parse(List<PdfWord> words) {
    if (words.isEmpty) {
      throw StatementFormatException(tr.pdfNoText);
    }
    final lines = _groupLines(words);
    final fullText = lines.map((l) => l.text).join('\n');
    if (!looksLikeMaib(fullText)) {
      throw StatementFormatException(tr.notMaibStatement);
    }

    final warnings = <String>[];
    final currency = RegExp(r'Valuta contului:\s*([A-Z]{3})')
            .firstMatch(fullText)
            ?.group(1) ??
        'MDL';
    final account =
        RegExp(r'cont:\s*(\d{6,})').firstMatch(fullText)?.group(1);
    final period = RegExp(r'(\d{2})\.(\d{2})\.(\d{4})\s*-\s*'
            r'(\d{2})\.(\d{2})\.(\d{4})')
        .firstMatch(fullText);
    DateTime? pStart, pEnd;
    if (period != null) {
      pStart = DateTime(int.parse(period.group(3)!),
          int.parse(period.group(2)!), int.parse(period.group(1)!));
      pEnd = DateTime(int.parse(period.group(6)!),
          int.parse(period.group(5)!), int.parse(period.group(4)!));
    }

    // --- Ancore: începuturi de rând, marcaje de secțiune, subsoluri ---
    final anchors = <_Anchor>[];
    for (final line in lines) {
      final ws = line.words;
      if (ws.length >= 2 && _date.hasMatch(ws[0].text) &&
          _date.hasMatch(ws[1].text)) {
        anchors.add(_Anchor(_AnchorType.row, line));
      } else if (ws.any((w) => w.text.startsWith('#Cardul'))) {
        anchors.add(_Anchor(_AnchorType.cardSection, line));
      } else if (ws.any((w) => w.text.startsWith('#Cont'))) {
        anchors.add(_Anchor(_AnchorType.accountSection, line));
      } else if (RegExp(r'^\d+ din \d+$').hasMatch(line.text.trim()) ||
          stripDiacritics(line.text).contains('Sfarsitul extrasului')) {
        anchors.add(_Anchor(_AnchorType.stop, line));
      } else if (_isHeaderLine(line.text)) {
        anchors.add(_Anchor(_AnchorType.stop, line));
      }
    }
    anchors.sort((a, b) {
      final p = a.line.page.compareTo(b.line.page);
      return p != 0 ? p : a.line.top.compareTo(b.line.top);
    });

    // --- Coloana „Suma în valuta tranzacției”, pe fiecare pagină ---
    final amountColumnByPage = <int, double>{};
    for (final line in lines) {
      final desc = line.words.where((w) => w.text == 'Descrierea');
      if (desc.isEmpty) continue;
      final descX = desc.first.left;
      final suma = words
          .where((w) =>
              w.page == line.page &&
              w.text == 'Suma' &&
              w.left > descX &&
              (w.top - line.top).abs() < 30)
          .toList()
        ..sort((a, b) => a.left.compareTo(b.left));
      if (suma.isNotEmpty) amountColumnByPage[line.page] = suma.first.left;
    }
    double? lastBoundary;

    // --- Atribuim fiecare cuvânt ancorei de deasupra lui ---
    final rowWords = <_Anchor, List<PdfWord>>{};
    for (final w in words) {
      final a = _anchorFor(anchors, w);
      if (a != null && a.type == _AnchorType.row) {
        rowWords.putIfAbsent(a, () => []).add(w);
      }
    }

    final out = <StatementTxn>[];
    var section = 'account';
    String? cardLast4;
    for (final a in anchors) {
      switch (a.type) {
        case _AnchorType.accountSection:
          section = 'account';
          continue;
        case _AnchorType.cardSection:
          section = 'card';
          final m = RegExp(r'(\d{4})\b').allMatches(a.line.text).toList();
          cardLast4 = m.isEmpty ? null : m.last.group(1);
          continue;
        case _AnchorType.stop:
          continue;
        case _AnchorType.row:
          break;
      }
      final boundary = amountColumnByPage[a.line.page] ?? lastBoundary;
      if (boundary == null) {
        warnings.add(tr.noTableHeader(a.line.page + 1));
        continue;
      }
      lastBoundary = boundary;
      try {
        final txns = _parseRow(a, rowWords[a] ?? const [], boundary - 3,
            section, cardLast4, currency);
        out.addAll(txns);
      } on FormatException catch (e) {
        warnings.add(tr.rowSkipped(a.line.text, e.message));
      }
    }

    if (out.isEmpty) {
      throw StatementFormatException(
          'Nu am găsit nicio tranzacție în extras.');
    }
    // Rândurile identice din același extras sunt tranzacții diferite: le
    // numerotăm, ca importul să nu le ia drept dubluri.
    final seen = <String, int>{};
    final numbered = <StatementTxn>[];
    for (final t in out) {
      final n = seen[t.hash] = (seen[t.hash] ?? 0) + 1;
      numbered.add(n == 1 ? t : t.withOccurrence(n));
    }
    return ParsedStatement(
      bank: 'maib',
      accountNumber: account,
      accountCurrency: currency,
      periodStart: pStart,
      periodEnd: pEnd,
      transactions: numbered,
      warnings: warnings,
    );
  }

  static bool _isHeaderLine(String text) {
    final t = stripDiacritics(text);
    return t.startsWith('Data') ||
        t.contains('Suma in valuta') ||
        t.contains('iesiri') ||
        t.startsWith('tranzactiei') ||
        t.startsWith('tranzactie');
  }

  List<StatementTxn> _parseRow(_Anchor a, List<PdfWord> ws, double boundary,
      String section, String? cardLast4, String accountCurrency) {
    final first = a.line.words;
    final date = DateTime.parse(first[0].text);
    final processed = DateTime.parse(first[1].text);
    final dateWords = {first[0], first[1]};

    final descWords = ws
        .where((w) => !dateWords.contains(w) && w.left < boundary)
        .toList()
      ..sort(_readingOrder);
    final numWords = ws.where((w) => w.left >= boundary).toList()
      ..sort(_readingOrder);

    final description = _joinLines(descWords);
    final numeric = numWords.map((w) => w.text).join(' ');
    final m = _amountWithCurrency.firstMatch(numeric);
    if (m == null) throw FormatException('sumă lipsă în "$numeric"');
    final original = double.parse(m.group(1)!.replaceAll(' ', ''));
    final cur = m.group(2)!;
    final rest = _money
        .allMatches(m.group(3)!)
        .map((x) => double.parse(x.group(0)!.replaceAll(' ', '')))
        .toList();
    if (rest.isEmpty) throw FormatException('suma în valuta contului lipsă');

    var accAmount = rest[0].abs();
    final fee = rest.length >= 3 ? rest[1].abs() : 0.0;
    final balance = rest.length >= 2 ? rest.last : null;
    final sign = original < 0 ? -1.0 : 1.0;
    // În valuta contului suma de pe rând include deja comisionul (soldul
    // scade cu ea, nu cu suma + comision): „MAIB P2P” 300 MDL + 30 comision
    // apare ca 330. Rândul principal ia suma fără comision, iar comisionul
    // (sau returul lui, la operațiunile anulate) e rândul separat de mai jos.
    final feeIncluded = fee > 0 && cur == accountCurrency && accAmount > fee;
    if (feeIncluded) accAmount -= fee;

    final card = section == 'card'
        ? cardLast4
        : RegExp(r'\*{2,}(\d{4})').firstMatch(description)?.group(1);
    final merchant = merchantForStatement(description, amount: sign * accAmount);
    final result = <StatementTxn>[
      StatementTxn(
        date: date,
        processedAt: processed,
        description: description,
        merchant: merchant,
        amount: round2(sign * accAmount),
        originalAmount: original,
        originalCurrency: cur,
        balanceAfter: fee > 0 ? null : balance,
        section: section,
        cardLast4: card,
      ),
    ];
    if (fee > 0) {
      result.add(StatementTxn(
        date: date,
        processedAt: processed,
        description: 'Comision $description',
        merchant: 'Comision bancar',
        amount: round2(feeIncluded ? sign * fee : -fee),
        originalAmount: feeIncluded ? sign * fee : -fee,
        originalCurrency: accountCurrency,
        balanceAfter: balance,
        section: section,
        cardLast4: card,
      ));
    }
    return result;
  }

  static int _readingOrder(PdfWord a, PdfWord b) {
    if ((a.top - b.top).abs() > 2.5) return a.top.compareTo(b.top);
    return a.left.compareTo(b.left);
  }

  static String _joinLines(List<PdfWord> ws) {
    final b = StringBuffer();
    double? lastTop;
    for (final w in ws) {
      if (lastTop != null) {
        b.write((w.top - lastTop).abs() > 2.5 ? '\n' : ' ');
      }
      b.write(w.text);
      lastTop = w.top;
    }
    return b.toString().trim();
  }

  static _Anchor? _anchorFor(List<_Anchor> anchors, PdfWord w) {
    _Anchor? best;
    for (final a in anchors) {
      if (a.line.page != w.page) continue;
      if (a.line.top <= w.top + 3) {
        best = a;
      } else {
        break;
      }
    }
    return best;
  }

  static List<_Line> _groupLines(List<PdfWord> words) {
    final sorted = [...words]..sort((a, b) {
        final p = a.page.compareTo(b.page);
        if (p != 0) return p;
        final t = a.top.compareTo(b.top);
        return t != 0 ? t : a.left.compareTo(b.left);
      });
    final lines = <_Line>[];
    for (final w in sorted) {
      final last = lines.isEmpty ? null : lines.last;
      if (last != null && last.page == w.page && (w.top - last.top).abs() <= 2.5) {
        last.words.add(w);
      } else {
        lines.add(_Line(w.page, w.top, [w]));
      }
    }
    for (final l in lines) {
      l.words.sort((a, b) => a.left.compareTo(b.left));
    }
    return lines;
  }
}

/// Numele afișat pentru o operațiune din extras. [amount] (semnat) deosebește
/// retragerea de numerar de depunerea la bancomat.
String merchantForStatement(String description, {double amount = -1}) {
  final t = matchForm(description);
  if (RegExp(r'\bSALARI').hasMatch(t)) return 'Salariu';
  if (t.startsWith('A2A DE')) return 'Transfer între conturile tale';
  if (t.startsWith('P2P DE INTRARE')) return 'Transfer primit';
  if (t.startsWith('TRANSFER MIA DE INTRARE')) return 'Transfer primit (MIA)';
  if (t.startsWith('P2P DE IESIRE') || t.startsWith('MAIB P2P')) {
    return 'Transfer trimis';
  }
  if (t.startsWith('TRANSFER MIA DE IESIRE')) return 'Transfer trimis (MIA)';
  if (t.contains('CASHBACK')) return 'Cashback maib';
  if (RegExp(r'^ACHITARE (CREDIT|DOBANDA|DOB|PENALITATE)').hasMatch(t)) {
    return 'Credit maib';
  }
  if (t.startsWith('ATM ')) {
    return amount > 0 ? 'Depunere numerar ATM' : 'Retragere numerar ATM';
  }
  return normalizeMerchant(description);
}

enum _AnchorType { row, accountSection, cardSection, stop }

class _Anchor {
  final _AnchorType type;
  final _Line line;
  _Anchor(this.type, this.line);
}

class _Line {
  final int page;
  final double top;
  final List<PdfWord> words;
  _Line(this.page, this.top, this.words);
  String get text => words.map((w) => w.text).join(' ');
}
