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

  /// Plată cu cardul încă „în procesare” la data extrasului (tabelul separat
  /// de la final, fără dată de procesare și fără sold). Apare din nou, ca
  /// rând obișnuit, într-un extras următor.
  final bool pending;

  /// Suma folosită în [hash], dacă diferă de [amount]: suma din coloana
  /// extrasului pentru un rând cu comision (vezi `_parseRow`). Așa, rândurile
  /// importate de versiunile vechi sunt recunoscute și corectate.
  final double? hashAmount;

  const StatementTxn({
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
    this.pending = false,
    this.hashAmount,
  });

  /// Amprentă stabilă: același rând din două extrase (ex. re-import sau
  /// perioade suprapuse) produce același hash.
  String get hash {
    final key = [
      'maib',
      date.toIso8601String().substring(0, 10),
      processedAt.toIso8601String().substring(0, 10),
      (hashAmount ?? amount).toStringAsFixed(2),
      originalAmount.toStringAsFixed(2),
      originalCurrency,
      matchForm(description),
      balanceAfter?.toStringAsFixed(2) ?? '',
      if (pending) 'pending',
    ].join('|');
    return sha1.convert(utf8.encode(key)).toString();
  }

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
/// La final poate urma „Tranzacții în procesare #Cardul”: plăți încă
/// neprocesate, cu o singură dată și fără sold.
///
/// Suma din coloana „ieșiri”/„intrări” include comisionul; coloana
/// „comision” arată doar partea de comision (verificat pe soldul de după
/// fiecare rând). Antetul extrasului are „Total ieșiri” și „Total intrări”,
/// cu care parserul își verifică rezultatul.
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
      } else if (ws.any((w) => w.text.startsWith('#Cardul')) &&
          stripDiacritics(line.text).toLowerCase().contains('in procesare')) {
        anchors.add(_Anchor(_AnchorType.pendingSection, line));
      } else if (ws.isNotEmpty && _date.hasMatch(ws[0].text)) {
        // O singură dată: rând „în procesare” (luat doar în acea secțiune).
        anchors.add(_Anchor(_AnchorType.pendingRow, line));
      } else if (ws.any((w) => w.text.startsWith('#Cardul'))) {
        anchors.add(_Anchor(_AnchorType.cardSection, line));
      } else if (ws.any((w) => w.text.startsWith('#Cont'))) {
        anchors.add(_Anchor(_AnchorType.accountSection, line));
      } else if (RegExp(r'^\d+ din \d+$').hasMatch(line.text.trim()) ||
          stripDiacritics(line.text).contains('Sfarsitul extrasului')) {
        anchors.add(_Anchor(_AnchorType.stop, line));
      } else if (_isHeaderLine(line.text)) {
        anchors.add(_Anchor(_AnchorType.header, line));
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
    // Ultimul rând de pe fiecare pagină, dacă după el nu începe altă secțiune:
    // descrierea lui poate continua pe pagina următoare, sub antetul tabelului.
    final carryOver = <int, _Anchor>{};
    _Anchor? lastRow;
    for (final a in anchors) {
      if (a.type == _AnchorType.row || a.type == _AnchorType.pendingRow) {
        lastRow = a;
      } else if (a.type == _AnchorType.accountSection ||
          a.type == _AnchorType.cardSection ||
          a.type == _AnchorType.pendingSection) {
        lastRow = null;
      } else if (a.type == _AnchorType.header && lastRow != null &&
          lastRow.line.page < a.line.page) {
        carryOver[a.line.page] = lastRow;
      }
    }
    final rowWords = <_Anchor, List<PdfWord>>{};
    for (final w in words) {
      var a = _anchorFor(anchors, w);
      if (a != null && a.type == _AnchorType.header && w.top > a.line.top + 2.5) {
        // Sub antet, înaintea primului rând al paginii: continuarea descrierii
        // de pe pagina anterioară (doar în coloana descrierii).
        final prev = carryOver[w.page];
        final col = amountColumnByPage[w.page];
        a = prev != null && col != null && w.left < col - 3 ? prev : null;
      }
      if (a != null && (a.type == _AnchorType.row || a.type == _AnchorType.pendingRow)) {
        rowWords.putIfAbsent(a, () => []).add(w);
      }
    }

    final out = <StatementTxn>[];
    var section = 'account';
    var pendingSection = false;
    String? cardLast4;
    var parsedOut = 0.0, parsedIn = 0.0;
    for (final a in anchors) {
      switch (a.type) {
        case _AnchorType.accountSection:
          section = 'account';
          pendingSection = false;
          continue;
        case _AnchorType.cardSection:
        case _AnchorType.pendingSection:
          section = 'card';
          pendingSection = a.type == _AnchorType.pendingSection;
          final m = RegExp(r'(\d{4})\b').allMatches(a.line.text).toList();
          cardLast4 = m.isEmpty ? null : m.last.group(1);
          continue;
        case _AnchorType.stop:
        case _AnchorType.header:
          continue;
        case _AnchorType.pendingRow:
          if (!pendingSection) continue;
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
        final (txns, column) = _parseRow(a, rowWords[a] ?? const [], boundary - 3,
            section, cardLast4, currency,
            pending: a.type == _AnchorType.pendingRow);
        out.addAll(txns);
        if (a.type == _AnchorType.row) {
          if (column < 0) {
            parsedOut += -column;
          } else {
            parsedIn += column;
          }
        }
      } on FormatException catch (e) {
        warnings.add(tr.rowSkipped(a.line.text, e.message));
      }
    }

    if (out.isEmpty) {
      throw StatementFormatException(
          'Nu am găsit nicio tranzacție în extras.');
    }

    // Verificare: sumele citite trebuie să dea „Total ieșiri/intrări” din
    // antetul extrasului; altfel ceva n-a fost citit (alt format de rând).
    final plain = stripDiacritics(fullText);
    double? total(String label) {
      final m = RegExp('$label\\s*:\\s*(-?\\d{1,3}(?:[ \\u00a0]\\d{3})*\\.\\d{2})')
          .firstMatch(plain);
      return m == null ? null : double.parse(m.group(1)!.replaceAll(RegExp(r'[ \u00a0]'), ''));
    }
    for (final (label, parsed) in [('Total iesiri', parsedOut), ('Total intrari', parsedIn)]) {
      final expected = total(label);
      if (expected != null && (expected - parsed).abs() > 0.005) {
        warnings.add(tr.statementTotalsMismatch(
            label, parsed.toStringAsFixed(2), expected.toStringAsFixed(2)));
      }
    }
    return ParsedStatement(
      bank: 'maib',
      accountNumber: account,
      accountCurrency: currency,
      periodStart: pStart,
      periodEnd: pEnd,
      transactions: out,
      warnings: warnings,
    );
  }

  static bool _isHeaderLine(String text) {
    final t = stripDiacritics(text);
    return t.startsWith('Data') ||
        t.startsWith('Descrierea') ||
        t.contains('Suma in valuta') ||
        t.contains('iesiri') ||
        t.startsWith('tranzactiei') ||
        t.startsWith('tranzactie');
  }

  /// Citește un rând. Întoarce tranzacțiile și suma din coloana
  /// „ieșiri” (negativă) sau „intrări”, pentru verificarea totalurilor.
  (List<StatementTxn>, double) _parseRow(_Anchor a, List<PdfWord> ws, double boundary,
      String section, String? cardLast4, String accountCurrency,
      {bool pending = false}) {
    final first = a.line.words;
    final date = DateTime.parse(first[0].text);
    final processed = pending ? date : DateTime.parse(first[1].text);
    final dateWords = pending ? {first[0]} : {first[0], first[1]};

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

    // Coloana „ieșiri”/„intrări” conține totalul, comisionul inclus.
    final total = rest[0].abs();
    final fee = rest.length >= 3 ? rest[1].abs() : 0.0;
    final balance = pending || rest.length < 2 ? null : rest.last;
    final sign = original < 0 ? -1.0 : 1.0;

    final card = section == 'card'
        ? cardLast4
        : RegExp(r'\*{2,}(\d{4})').firstMatch(description)?.group(1);
    final merchant = merchantForStatement(description);
    final result = <StatementTxn>[];
    // Fără comision: un singur rând. Cu comision: operațiunea (totalul minus
    // comisionul) și comisionul separat, ca suma lor să fie cea din extras.
    // La o anulare (intrare) comisionul revine, deci e pozitiv.
    final main = round2(sign * (total - fee));
    if (fee == 0 || main.abs() >= 0.005) {
      result.add(StatementTxn(
        date: date,
        processedAt: processed,
        description: description,
        merchant: merchant,
        amount: main,
        originalAmount: original,
        originalCurrency: cur,
        balanceAfter: fee > 0 ? null : balance,
        section: section,
        cardLast4: card,
        pending: pending,
        hashAmount: fee > 0 ? round2(sign * total) : null,
      ));
    }
    if (fee > 0) {
      result.add(StatementTxn(
        date: date,
        processedAt: processed,
        description: 'Comision $description',
        merchant: 'Comision bancar',
        amount: round2(sign * fee),
        // Rămâne negativ, ca la versiunile vechi: intră în hash.
        originalAmount: round2(-fee),
        originalCurrency: accountCurrency,
        balanceAfter: balance,
        section: section,
        cardLast4: card,
        pending: pending,
        // Versiunile vechi salvau comisionul mereu negativ.
        hashAmount: round2(-fee),
      ));
    }
    return (result, round2(sign * total));
  }

  static int _readingOrder(PdfWord a, PdfWord b) {
    if (a.page != b.page) return a.page.compareTo(b.page);
    if ((a.top - b.top).abs() > 2.5) return a.top.compareTo(b.top);
    return a.left.compareTo(b.left);
  }

  static String _joinLines(List<PdfWord> ws) {
    final b = StringBuffer();
    double? lastTop;
    int? lastPage;
    for (final w in ws) {
      if (lastTop != null) {
        b.write((w.top - lastTop).abs() > 2.5 || w.page != lastPage ? '\n' : ' ');
      }
      b.write(w.text);
      lastTop = w.top;
      lastPage = w.page;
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

/// Numele afișat pentru o operațiune din extras.
String merchantForStatement(String description) {
  final t = matchForm(description);
  if (t.startsWith('A2A DE INTRARE') || t.startsWith('P2P DE INTRARE')) {
    return 'Transfer primit';
  }
  if (t.startsWith('A2A DE IESIRE') || t.startsWith('P2P DE IESIRE')) {
    return 'Transfer trimis';
  }
  if (t.contains('CASHBACK')) return 'Cashback maib';
  if (RegExp(r'^ACHITARE (CREDIT|DOBANDA|DOB|PENALITATE)').hasMatch(t)) {
    return 'Credit maib';
  }
  if (t.startsWith('ATM ')) return 'Retragere numerar ATM';
  return normalizeMerchant(description);
}

enum _AnchorType { row, pendingRow, accountSection, cardSection, pendingSection, header, stop }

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
