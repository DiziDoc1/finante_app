import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// 1234.5 → "1.234,50 lei" (separatorii depind de limba aleasă)
String money(double v, {String currency = 'MDL', bool short = false}) {
  final s = NumberFormat.decimalPatternDigits(
          locale: currentLang, decimalDigits: short ? 0 : 2)
      .format(v);
  return currency == 'MDL' ? '$s ${tr.currencyLei}' : '$s $currency';
}

String monthName(DateTime d) => DateFormat('LLLL', currentLang).format(d);
String monthYear(DateTime d) => '${_cap(monthName(d))} ${d.year}';
String monthShort(DateTime d) =>
    DateFormat('LLL', currentLang).format(d).replaceAll('.', '');

/// "18 noiembrie 2026"
String dayLong(DateTime d) => DateFormat('d MMMM y', currentLang).format(d);

/// "Marți, 18 noiembrie"
String dayHeader(DateTime d) =>
    _cap(DateFormat('EEEE, d MMMM', currentLang).format(d));

String dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String dateTime(DateTime d) => '${dateShort(d)} ${hm(d)}';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
