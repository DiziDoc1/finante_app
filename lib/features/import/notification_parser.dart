import '../../core/text_utils.dart';

/// Rezultatul parsării unei notificări de plată.
class ParsedNotification {
  final String merchant;

  /// Suma semnată (negativ = plată).
  final double amount;
  final String currency;
  final String? cardLast4;
  final DateTime date;

  /// Text pentru regulile de categorisire. Pentru transferurile maib e scris
  /// ca în extras („A2A de iesire…”, „P2P de intrare…”), ca aceleași reguli
  /// să le pună în aceleași categorii.
  final String description;

  const ParsedNotification({
    required this.merchant,
    required this.amount,
    required this.currency,
    required this.cardLast4,
    required this.date,
    String? description,
  }) : description = description ?? merchant;

  @override
  String toString() => '$merchant $amount $currency (*$cardLast4)';
}

/// Pachetele Android urmărite implicit (potrivire după prefix).
const defaultNotificationPackages = <String>[
  'com.google.android.apps.walletnfcrel', // Google Wallet / Google Pay

  'md.maib', // aplicația maib (orice pachet care începe cu md.maib)
];

/// Parser pentru notificări de plată.
///
/// Google Wallet arată de obicei titlul = comerciantul, iar textul = suma
/// și cardul, ex. titlu „Linella”, text „81,63 L cu Mastercard •••• 1234”.
/// Aplicația maib pune totul în text, ex. „Plata 82.00 MDL LINELLA 118 …”.
/// Parserul e tolerant: caută o sumă cu valută oriunde în notificare, iar
/// comerciantul îl ia din titlu sau din textul rămas.
/// Notificare cu un cod de unică folosință (OTP, 3-D Secure, parolă): nu se
/// salvează nicăieri. Aceeași regulă ca `isSecretCode` din
/// BankNotificationListener.kt (care o aplică înainte de coadă).
bool isSecretCode(String s) =>
    _codeWords.hasMatch(s) && _codeNumber.hasMatch(s);

final _codeWords = RegExp(
    r'(?<![\p{L}])(cod(ul)?|code|otp|parol[aă]|password|pin|3-?d ?secure|код|кода|пароль)(?![\p{L}])',
    caseSensitive: false,
    unicode: true);
final _codeNumber = RegExp(
    r'(?<![\d.,*•])\d{4,8}(?!\d|[.,]\d)(?!\s*(mdl|lei|l\b|usd|eur|ron|rub|uah|\$|€))',
    caseSensitive: false);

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

    final maib = _parseMaib(text.isNotEmpty ? text : title, postedAt);
    if (maib != null) return maib;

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

  // Formatele aplicației maib (maibank), ex.:
  //   „Achitare cu succes în sumă de 145 MDL la LINELLA 118. Sold disponibil: …”
  //   „Transferul în sumă de 2500 MDL de pe cardul ***1234 către contul
  //    22500000000 a fost procesat cu succes. Sold disponibil: 9 000 MDL.”
  static final _maibSum = RegExp(
      '^\\s*(.*?)\\s+[îi]n sum[aă] de\\s+$_num\\s*$_cur(?![A-Za-z])(.*)\$',
      caseSensitive: false,
      dotAll: true);
  static final _maibTail = RegExp(
      r'(\.\s+|\s*[,;]?\s*)(sold\b|disponibil|a fost|(de pe |cu |prin )?cardul\b|[*•]{2,}\d{4})',
      caseSensitive: false);
  static final _maibAccount = RegExp(r'c[aă]tre contul\s*(\d{4,})', caseSensitive: false);
  static final _maibToCard = RegExp(r'c[aă]tre cardul', caseSensitive: false);
  static final _maibCard = RegExp(r'[*•]{2,}\s?(\d{4})\b');
  static final _maibFromCard =
      RegExp(r'de pe cardul\s*\d{0,6}\s?[*•]{2,}\s?(\d{4})\b', caseSensitive: false);
  static final _maibToCardNum =
      RegExp(r'c[aă]tre cardul\s*\d{0,6}\s?[*•]{2,}\s?(\d{4})\b', caseSensitive: false);

  ParsedNotification? _parseMaib(String text, DateTime postedAt) {
    final m = _maibSum.firstMatch(text);
    if (m == null) return null;
    final kind = matchForm(m.group(1)!);
    final value = parseLocaleAmount(m.group(2)!);
    final currency = _currencyMap[m.group(3)!.toUpperCase()];
    if (value == null || value == 0 || currency == null) return null;
    final rest = m.group(4)!;
    // Cardul propriu (de pe care pleacă sau pe care vin banii) și, pentru
    // transferuri, celălalt card, dacă notificarea îl numește.
    final fromCard = _maibFromCard.firstMatch(text)?.group(1);
    final toCard = _maibToCardNum.firstMatch(text)?.group(1);
    final cards = [for (final c in _maibCard.allMatches(text)) c.group(1)!];
    final card = fromCard ?? cards.where((c) => c != toCard).firstOrNull;

    if (kind.startsWith('TRANSFER')) {
      final account = _maibAccount.firstMatch(rest)?.group(1);
      final incoming = account == null &&
          !_maibToCard.hasMatch(rest) &&
          (_incoming.hasMatch(text) ||
              RegExp(r'^\s*pe cardul', caseSensitive: false).hasMatch(rest));
      // Descrierea e scrisă ca în extras și numește cardurile, ca un
      // transfer între cardurile proprii să fie recunoscut.
      final String merchant, description;
      final String? self;
      if (incoming) {
        self = cards.where((c) => c != fromCard).firstOrNull;
        merchant = 'Transfer primit';
        description = [
          'P2P de intrare pe cardul',
          if (self != null) '***$self',
          if (fromCard != null) 'de pe cardul ***$fromCard',
        ].join(' ');
      } else if (account != null) {
        self = card;
        merchant = 'Transfer între conturile tale';
        description = [
          'A2A de iesire',
          if (self != null) 'de pe cardul ***$self',
          'pe cont $account',
        ].join(' ');
      } else {
        self = card;
        merchant = 'Transfer trimis';
        description = [
          'P2P de iesire de pe cardul',
          if (self != null) '***$self',
          if (toCard != null) 'catre cardul ***$toCard',
        ].join(' ');
      }
      return ParsedNotification(
        merchant: merchant,
        amount: round2(incoming ? value : -value),
        currency: currency,
        cardLast4: self,
        date: postedAt,
        description: description,
      );
    }

    // Plată la comerciant: numele e după „la”, până la „Sold …”/„cardul …”.
    var name = rest.replaceFirst(RegExp(r'^\s*(la|către|catre|în|in)\s+', caseSensitive: false), '');
    final cut = _maibTail.firstMatch(name);
    if (cut != null) name = name.substring(0, cut.start);
    name = name.replaceAll(RegExp(r'^[\s.,:;\-–]+|[\s.,:;\-–]+$'), '').trim();
    final incoming = _incoming.hasMatch(kind);
    return ParsedNotification(
      merchant: name.isEmpty ? 'Necunoscut' : name,
      amount: round2(incoming ? value : -value),
      currency: currency,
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
