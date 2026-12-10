/// Utilitare de text folosite de parsere și de categorizator.
library;

const _diacritics = {
  'ă': 'a', 'â': 'a', 'î': 'i', 'ș': 's', 'ş': 's', 'ț': 't', 'ţ': 't',
  'Ă': 'A', 'Â': 'A', 'Î': 'I', 'Ș': 'S', 'Ş': 'S', 'Ț': 'T', 'Ţ': 'T',
  'é': 'e', 'è': 'e', 'ü': 'u', 'ö': 'o', 'ä': 'a',
};

String stripDiacritics(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    b.write(_diacritics[ch] ?? ch);
  }
  return b.toString();
}

/// Forma folosită pentru potrivirea regulilor: majuscule, fără diacritice,
/// orice caracter non-alfanumeric devine spațiu, spații comprimate.
/// "GOOGLE*TELEGRAM" → "GOOGLE TELEGRAM", "Dob. Sold" → "DOB SOLD".
String matchForm(String s) => stripDiacritics(s)
    .toUpperCase()
    .replaceAll(RegExp(r'[^A-Z0-9]+'), ' ')
    .trim();

const _legalSuffixes = {'SRL', 'S', 'R', 'L', 'SA', 'ICS', 'II', 'IM', 'ÎI'};
const _noiseWords = {'PECO', 'RETAIL', 'MO', 'COM', 'C'};

/// Numele „frumos” al comerciantului, folosit pentru afișare și grupare.
///
/// "LINELLA 118" → "Linella", "KAUFLAND 1140 C(51)" → "Kaufland",
/// "ROMPETROL PECO 86" → "Rompetrol", "Spotify P48BD8B581" → "Spotify",
/// "GOOGLE*TELEGRAM" → "Telegram", "NOW OIL RETAIL SRL" → "Now Oil".
String normalizeMerchant(String raw) {
  var s = raw.replaceAll('\n', ' ').trim();
  if (s.isEmpty) return 'Necunoscut';

  // Plăți prin QR MIA: "Achitare prin QR MIA Codru Creativ S.r.l."
  final qr = RegExp(r'achitare prin qr mia\s+(.*)', caseSensitive: false)
      .firstMatch(s);
  if (qr != null) s = qr.group(1)!;

  // Procesatori de plăți: "GOOGLE*TELEGRAM", "PAYPAL *STEAM"
  final star = s.indexOf('*');
  if (star > 0 && star < s.length - 1) {
    final after = s.substring(star + 1).trim();
    if (after.length >= 3) s = after;
  }

  final words = s
      .split(RegExp(r'[\s,]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final kept = <String>[];
  for (final w in words) {
    final clean = w.replaceAll(RegExp(r'[^\p{L}\p{N}&]', unicode: true), '');
    if (clean.isEmpty) continue;
    final up = stripDiacritics(clean).toUpperCase();
    // Un cuvânt cu cifre (număr de magazin, cod) încheie numele, dar nu
    // când e primul (ex. "L197", "21 Century").
    if (RegExp(r'\d').hasMatch(clean) && kept.isNotEmpty) break;
    if (kept.isNotEmpty && _legalSuffixes.contains(up)) continue;
    if (kept.isNotEmpty && _noiseWords.contains(up)) continue;
    kept.add(clean);
    if (kept.length >= 4) break;
  }
  if (kept.isEmpty) return titleCase(s);
  return titleCase(kept.join(' '));
}

String titleCase(String s) => s
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => w.length <= 1
        ? w.toUpperCase()
        : w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');

/// Parsează o sumă scrisă în format local: "1 234,56", "1,234.56",
/// "81,63", "81.63", "1 100.00". Întoarce null dacă nu e un număr.
double? parseLocaleAmount(String input) {
  var s = input.trim().replaceAll(RegExp(r'[\s  ]'), '');
  if (s.isEmpty) return null;
  var negative = false;
  if (s.startsWith('-') || s.startsWith('−')) {
    negative = true;
    s = s.substring(1);
  } else if (s.startsWith('+')) {
    s = s.substring(1);
  }
  final lastComma = s.lastIndexOf(',');
  final lastDot = s.lastIndexOf('.');
  if (lastComma >= 0 && lastDot >= 0) {
    // Separatorul zecimal este cel care apare ultimul.
    if (lastComma > lastDot) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
  } else if (lastComma >= 0) {
    final decimals = s.length - lastComma - 1;
    s = decimals == 3 && s.indexOf(',') == lastComma && s.length > 4
        ? s.replaceAll(',', '') // "1,234" = mii
        : s.replaceAll(',', '.');
  }
  final v = double.tryParse(s);
  if (v == null) return null;
  return negative ? -v : v;
}

double round2(double v) => (v * 100).roundToDouble() / 100;
