import 'package:finante_app/features/import/receipt_parser.dart';
import 'package:finante_app/features/import/receipt_scanner.dart';
import 'package:flutter/painting.dart' show Rect;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final p = ReceiptParser();

  test('bon fiscal tipic: comerciant, produse, total, dată', () {
    final r = p.parse('''
LINELLA S.R.L.
Magazin nr. 12
IDNO 1002600012345
str. Stefan cel Mare 1, Chisinau
BON FISCAL
Lapte Lapmol 2.5% 1L  1.000 x 21.90  21.90 A
Paine alba  2 x 7.50  15.00 A
Banane  1.235 x 29.90  36.93 A
SUBTOTAL  73.83
TOTAL  73.83
NUMERAR  100.00
REST  26.17
10.12.2026 14:33
Multumim pentru cumparaturi!
''');
    expect(r.merchant, 'Linella');
    expect(r.total, 73.83);
    expect(r.date, DateTime(2026, 12, 10, 14, 33));
    expect(r.items, ['Lapte Lapmol 2.5% 1L', 'Paine alba', 'Banane']);
  });

  test('totalul pe rândul următor și suma cu virgulă', () {
    final r = p.parse('''
Farmacia Familiei
TOTAL DE PLATA
1 234,50
Data: 05-11-2026
''');
    expect(r.merchant, 'Farmacia Familiei');
    expect(r.total, 1234.50);
    expect(r.date, DateTime(2026, 11, 5, 12));
  });

  test('fără etichetă TOTAL: cea mai mare sumă, fără numerar/rest', () {
    final r = p.parse('''
Cafenea Tucano
Cappuccino 45.00
Croissant 30.00
75.00
NUMERAR 200.00
''');
    expect(r.total, 75.00);
    expect(r.merchant, 'Cafenea Tucano');
  });

  test('bon în rusă', () {
    final r = p.parse('''
Магазин Номер Один
Хлеб  9.90
ИТОГО  9.90
01.12.26
''');
    expect(r.total, 9.90);
    expect(r.date, DateTime(2026, 12, 1, 12));
  });

  test('etichetă de produs: doar denumirea', () {
    final r = p.parse('Ulei de floarea soarelui\nFloria 1L');
    expect(r.total, isNull);
    expect(r.merchant, isNotNull);
  });

  test('rândurile OCR din coloane separate se unesc după înălțime', () {
    final text = receiptRows([
      ('73.83', const Rect.fromLTWH(300, 402, 60, 20)),
      ('LINELLA', const Rect.fromLTWH(100, 10, 120, 24)),
      ('TOTAL', const Rect.fromLTWH(20, 400, 80, 22)),
      ('Paine 15.00', const Rect.fromLTWH(20, 300, 200, 22)),
    ]);
    expect(text, 'LINELLA\nPaine 15.00\nTOTAL  73.83');
    expect(p.parse(text).total, 73.83);
  });

  test('text gol', () {
    expect(p.parse('').isEmpty, isTrue);
  });
}
