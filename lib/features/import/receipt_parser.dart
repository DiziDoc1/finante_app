import '../../core/text_utils.dart';

/// Datele extrase dintr-un bon fiscal (sau de pe eticheta unui produs)
/// fotografiat cu telefonul. Orice câmp poate lipsi: utilizatorul verifică
/// și completează în editor înainte de salvare.
class ParsedReceipt {
  final String? merchant;
  final double? total;
  final DateTime? date;

  /// Denumirile produselor găsite pe bon (fără prețuri).
  final List<String> items;

  const ParsedReceipt({this.merchant, this.total, this.date, this.items = const []});

  bool get isEmpty => merchant == null && total == null && date == null && items.isEmpty;
}

/// Citește textul recunoscut (OCR) de pe un bon fiscal din Moldova.
///
/// Textul vine pe rânduri, cu eticheta și suma pe același rând când OCR-ul
/// le-a putut alinia (vezi `receipt_scanner.dart`). Regulile sunt toleranțe
/// simple, nu un format strict: bonurile diferă de la un magazin la altul.
class ReceiptParser {
  static final _amount = RegExp(r'(?<![\d.,])-?\d{1,3}(?:[  ]?\d{3})*[.,]\d{2}(?![\d])');
  static final _date = RegExp(
      r'\b(\d{1,2})[./-](\d{1,2})[./-](\d{4}|\d{2})\b(?:\D{0,3}(\d{1,2}):(\d{2}))?');

  /// Rândul cu totalul de plată (nu subtotal, nu TVA).
  static final _totalLabel = RegExp(
      r'\b(TOTAL(\s+DE\s+PLATA)?|SUMA\s+TOTALA|SUMA\s+DE\s+PLATA|ДО\s+ОПЛАТЫ|ИТОГО?|ВСЕГО|К\s+ОПЛАТЕ)\b');
  static final _notTotal = RegExp(r'SUBTOTAL|TVA|НДС|ПОДИТОГ|REDUCERE|SKIDKA|СКИДКА');

  /// Rânduri care nu sunt nici comerciant, nici produs.
  static final _noise = RegExp(
      r'IDNO|COD\s*FISCAL|C\.?F\.?\b|BON\s+FISCAL|ФИСКАЛЬН|ADRES|\bSTR\b|\bSTR\.|\bTEL\b|'
      r'\bNR\b|CASIER|КАССИР|NUMERAR|CASH|CARD|REST\b|СДАЧА|НАЛИЧН|MULTUMIM|СПАСИБО|'
      r'TVA|НДС|SUBTOTAL|TOTAL|ИТОГ|ВСЕГО|^\W*$|REG\.|MD-\d|ZNR|NR\.\s*BON|'
      r'BINE ATI VENIT|DATA|ORA|ВРЕМЯ|ДАТА');

  ParsedReceipt parse(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const ParsedReceipt();
    final upper = [for (final l in lines) stripDiacritics(l).toUpperCase()];

    // --- Total ---
    double? total;
    var totalLine = -1;
    for (var i = 0; i < lines.length && total == null; i++) {
      if (!_totalLabel.hasMatch(upper[i]) || _notTotal.hasMatch(upper[i])) continue;
      total = _lastAmount(lines[i]);
      // OCR-ul pune uneori suma pe rândul următor.
      if (total == null && i + 1 < lines.length) total = _lastAmount(lines[i + 1]);
      if (total != null) totalLine = i;
    }
    if (total == null) {
      // Fără etichetă: cea mai mare sumă de pe bon, ignorând plata în numerar
      // și restul (care pot fi mai mari decât totalul).
      final candidates = <double>[];
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(r'NUMERAR|CASH|REST\b|НАЛИЧН|СДАЧА').hasMatch(upper[i])) continue;
        for (final m in _amount.allMatches(lines[i])) {
          final v = parseLocaleAmount(m.group(0)!);
          if (v != null && v > 0) candidates.add(v);
        }
      }
      if (candidates.isNotEmpty) total = candidates.reduce((a, b) => a > b ? a : b);
    }

    // --- Data ---
    DateTime? date;
    for (final l in lines) {
      final m = _date.firstMatch(l);
      if (m == null) continue;
      final d = int.parse(m.group(1)!), mo = int.parse(m.group(2)!);
      var y = int.parse(m.group(3)!);
      if (y < 100) y += 2000;
      if (d < 1 || d > 31 || mo < 1 || mo > 12 || y < 2015) continue;
      final h = m.group(4) == null ? 12 : int.parse(m.group(4)!);
      final mi = m.group(5) == null ? 0 : int.parse(m.group(5)!);
      date = DateTime(y, mo, d, h.clamp(0, 23), mi.clamp(0, 59));
      break;
    }

    // --- Comerciant: primul rând cu text, din antet ---
    String? merchant;
    final headerEnd = totalLine >= 0 ? totalLine : lines.length;
    for (var i = 0; i < headerEnd && i < 6; i++) {
      final u = upper[i];
      if (_noise.hasMatch(u) || _amount.hasMatch(lines[i]) || _date.hasMatch(lines[i])) continue;
      if (RegExp(r'[A-ZА-Я]{3,}').hasMatch(u)) {
        merchant = normalizeMerchant(lines[i]);
        if (merchant == 'Necunoscut') merchant = null;
        if (merchant != null) break;
      }
    }

    // --- Produse: rânduri cu text și o sumă, înainte de total ---
    final items = <String>[];
    for (var i = 0; i < headerEnd; i++) {
      final u = upper[i];
      if (_noise.hasMatch(u) || !_amount.hasMatch(lines[i])) continue;
      final name = lines[i]
          .replaceAll(_amount, '')
          .replaceAll(RegExp(r'\d+([.,]\d+)?\s*[xX*]\s*'), '')
          .replaceAll(RegExp(r'\s+[A-ZА-Я]$'), '') // cota TVA de la final (A, B…)
          .replaceAll(RegExp(r'\s{2,}'), ' ')
          .trim();
      if (RegExp(r'[A-Za-zА-Яа-яĂÂÎȘȚăâîșț]{3,}').hasMatch(name)) items.add(name);
    }

    return ParsedReceipt(merchant: merchant, total: total, date: date, items: items);
  }

  double? _lastAmount(String line) {
    final ms = _amount.allMatches(line).toList();
    if (ms.isEmpty) return null;
    return parseLocaleAmount(ms.last.group(0)!);
  }
}
