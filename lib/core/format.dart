import 'package:intl/intl.dart';

final _money = NumberFormat.decimalPatternDigits(locale: 'ro', decimalDigits: 2);
final _moneyShort = NumberFormat.decimalPatternDigits(locale: 'ro', decimalDigits: 0);

/// 1234.5 → "1.234,50 lei"
String money(double v, {String currency = 'MDL', bool short = false}) {
  final s = (short ? _moneyShort : _money).format(v);
  return currency == 'MDL' ? '$s lei' : '$s $currency';
}

const _months = [
  'ianuarie', 'februarie', 'martie', 'aprilie', 'mai', 'iunie', 'iulie',
  'august', 'septembrie', 'octombrie', 'noiembrie', 'decembrie'
];
const _monthsShort = [
  'ian', 'feb', 'mar', 'apr', 'mai', 'iun', 'iul', 'aug', 'sep', 'oct',
  'nov', 'dec'
];
const _weekdays = ['luni', 'marți', 'miercuri', 'joi', 'vineri', 'sâmbătă',
  'duminică'];

String monthName(DateTime d) => _months[d.month - 1];
String monthYear(DateTime d) => '${_cap(monthName(d))} ${d.year}';
String monthShort(DateTime d) => _monthsShort[d.month - 1];

/// "18 noiembrie 2026"
String dayLong(DateTime d) => '${d.day} ${monthName(d)} ${d.year}';

/// "marți, 18 noiembrie"
String dayHeader(DateTime d) =>
    '${_cap(_weekdays[d.weekday - 1])}, ${d.day} ${monthName(d)}';

String dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String dateTime(DateTime d) =>
    '${dateShort(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
