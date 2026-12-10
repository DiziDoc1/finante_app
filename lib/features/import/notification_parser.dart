import '../../core/text_utils.dart';

/// Rezultatul parsării unei notificări de plată.
class ParsedNotification {
  final String merchant;

  /// Suma semnată (negativ = plată).
  final double amount;
  final String currency;
  final String? cardLast4;
  final DateTime date;

  const ParsedNotification({
    required this.merchant,
    required this.amount,
    required this.currency,
    required this.cardLast4,
    required this.date,
  });

  @override
  String toString() => '$merchant $amount $currency (*$cardLast4)';
}

/// Pachetele Android urmărite implicit (potrivire după prefix).
const defaultNotificationPackages = <String>[
  'com.google.android.apps.walletnfcrel', // Google Wallet / Google Pay
  'com.google.android.gms', // unele notificări Google Pay vin de aici
  'md.maib', // aplicația maib (orice pachet care începe cu md.maib)
];

/// Parser pentru notificări de plată.
///
/// Google Wallet arată de obicei titlul = comerciantul, iar textul = suma
/// și cardul, ex. titlu „Linella”, text „81,63 L cu Mastercard •••• 1234”.
/// Aplicația maib pune totul în text, ex. „Plata 82.00 MDL LINELLA 118 …”.
/// Parserul e tolerant: caută o sumă cu valută oriunde în notificare, iar
/// comerciantul îl ia din titlu sau din textul rămas.
class NotificationParser {
  static const _currencyMap = {
    'MDL': 'MDL', 'L': 'MDL', 'LEI': 'MDL', 'LEU': 'MDL',
    'EUR': 'EUR', '€': 'EUR',
    'USD': 'USD', r'$': 'USD',
    'RON': 'RON', 'GBP': 'GBP', '£': 'GBP', 'UAH': 'UAH',
  };

  static final _num = r'(\d{1,3}(?:[   .]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)';
  static final _cur = r'(MDL|EUR|USD|RON|GBP|UAH|LEI|LEU|L|€|\$|£)';
  static final _amountAfter = RegExp('(-|−)?\\s?$_num\\s?$_cur(?![A-Za-z])',
      caseSensitive: false);
  static final _amountBefore =
      RegExp('$_cur\\s?(-|−)?\\s?$_num', caseSensitive: false);
  static final _card = RegExp(r'(?:[•*·.]{2,}|\bcard\w*\s*[*•·]*)\s?(\d{4})\b',
      caseSensitive: false);

  static final _declined = RegExp(
      r'respins|refuzat|declined|insuficient|esuat|eșuat|failed|nereușit',
      caseSensitive: false);
  static final _incoming = RegExp(
      r'primit|încasat|incasat|alimentare|intrare|refund|rambursare|returnat|received|credited',
      caseSensitive: false);
  static final _noise = RegExp(
      r'\b(plata|plată|achitare|tranzac\w*|cumpărătur\w*|cumparatur\w*|'
      r'cu|la|prin|card\w*|mastercard|visa|maestro|google pay|disponibil\w*|'
      r'sold\w*|suma|ai plătit|ai platit|payment|paid|at|with)\b',
      caseSensitive: false);

  ParsedNotification? parse({
    required String packageName,
    required String title,
    required String text,
    required DateTime postedAt,
  }) {
    final all = '$title\n$text';
    if (_declined.hasMatch(all)) return null;

    // Suma: întâi în text, apoi în titlu.
    _Amount? amt = _findAmount(text) ?? _findAmount(title);
    if (amt == null || amt.value == 0) return null;

    final card = _card.firstMatch(all)?.group(1);
    final incoming = _incoming.hasMatch(all) && !amt.explicitMinus;
    final signed = incoming ? amt.value.abs() : -amt.value.abs();

    // Comerciantul: titlul, dacă nu conține suma și nu e un titlu generic.
    String merchant;
    final titleClean = title.trim();
    final genericTitle = RegExp(
            r'^(maib|google (pay|wallet)|wallet|plat[aă]|tranzac\S*|notificare)$',
            caseSensitive: false)
        .hasMatch(titleClean);
    if (titleClean.isNotEmpty &&
        !genericTitle &&
        _findAmount(titleClean) == null) {
      merchant = titleClean;
    } else {
      merchant = _merchantFromText(text, amt.match);
    }
    if (merchant.isEmpty) merchant = 'Necunoscut';

    return ParsedNotification(
      merchant: merchant,
      amount: round2(signed),
      currency: amt.currency,
      cardLast4: card,
      date: postedAt,
    );
  }

  _Amount? _findAmount(String s) {
    final cleaned = s.replaceAll(_card, ' ');
    for (final m in _amountAfter.allMatches(cleaned)) {
      final v = parseLocaleAmount(m.group(2)!);
      final cur = _currencyMap[m.group(3)!.toUpperCase()];
      if (v != null && cur != null) {
        return _Amount(v, cur, m.group(1) != null, m.group(0)!);
      }
    }
    for (final m in _amountBefore.allMatches(cleaned)) {
      final v = parseLocaleAmount(m.group(3)!);
      final cur = _currencyMap[m.group(1)!.toUpperCase()];
      if (v != null && cur != null) {
        return _Amount(v, cur, m.group(2) != null, m.group(0)!);
      }
    }
    return null;
  }

  String _merchantFromText(String text, String amountText) {
    var s = text.replaceFirst(amountText, ' ');
    // Taie tot ce urmează după „Disponibil”/„Sold” (soldul rămas).
    s = s.split(RegExp(r'disponibil|sold|balance', caseSensitive: false)).first;
    s = s.replaceAll(_card, ' ').replaceAll(_noise, ' ');
    s = s.replaceAll(RegExp(r'\d{2}[./]\d{2}([./]\d{2,4})?'), ' '); // date
    s = s.replaceAll(RegExp(r'\d{1,2}:\d{2}'), ' '); // ore
    s = s.replaceAll(RegExp(r'[:;|]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[\s.,\-–]+|[\s.,\-–]+$'), '');
    return s;
  }
}

class _Amount {
  final double value;
  final String currency;
  final bool explicitMinus;
  final String match;
  _Amount(this.value, this.currency, this.explicitMinus, this.match);
}
