import 'package:finante_app/features/import/notification_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final p = NotificationParser();
  final at = DateTime(2026, 11, 25, 14, 30);
  const wallet = 'com.google.android.apps.walletnfcrel';

  ParsedNotification? parse(String title, String text, {String pkg = wallet}) =>
      p.parse(packageName: pkg, title: title, text: text, postedAt: at);

  group('Google Wallet / Google Pay', () {
    test('titlu = comerciant, text = sumă în „L”', () {
      final n = parse('Linella', '81,63 L cu Mastercard •••• 1234')!;
      expect(n.merchant, 'Linella');
      expect(n.amount, -81.63);
      expect(n.currency, 'MDL');
      expect(n.cardLast4, '1234');
      expect(n.date, at);
    });

    test('sumă cu separator de mii și MDL', () {
      final n = parse('Rompetrol', 'MDL 1 250,00 · Visa ••1234')!;
      expect(n.amount, -1250.00);
      expect(n.cardLast4, '1234');
    });

    test('valută străină', () {
      final n = parse('Spotify', '5,49 USD')!;
      expect(n.amount, -5.49);
      expect(n.currency, 'USD');
    });

    test('simbolul euro', () {
      final n = parse('Zalando', '€138.55')!;
      expect(n.amount, -138.55);
      expect(n.currency, 'EUR');
    });

    test('tranzacția respinsă este ignorată', () {
      expect(parse('maib', '50,00 L · Respinsă'), isNull);
    });

    test('notificare fără sumă este ignorată', () {
      expect(parse('Google Wallet', 'Cardul tău este gata de utilizare'), isNull);
    });

    test('„L” din cuvinte nu e luat drept valută', () {
      expect(parse('Promo', 'Ai 5 Lucruri noi'), isNull);
    });
  });

  group('Notificări în stil bancă (totul în text)', () {
    test('plată cu comerciant în text', () {
      final n = parse('maib', 'Plata 82.00 MDL LINELLA 118. Card *1234. Disponibil: 1 015.46 MDL',
          pkg: 'md.maib.mobile')!;
      expect(n.amount, -82.00);
      expect(n.merchant, 'LINELLA 118');
      expect(n.cardLast4, '1234');
    });

    test('încasare = sumă pozitivă', () {
      final n = parse('maib', 'Ai primit 500,00 MDL pe card *1234', pkg: 'md.maib.mobile')!;
      expect(n.amount, 500.00);
    });

    test('titlu generic → comerciantul se ia din text', () {
      final n = parse('Tranzacție', 'Achitare 129,00 lei la NOW OIL RETAIL SRL', pkg: 'md.maib')!;
      expect(n.amount, -129.00);
      expect(n.merchant, 'NOW OIL RETAIL SRL');
    });
  });
}
