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

  group('aplicația maib (md.maib.maibank)', () {
    const maib = 'md.maib.maibank';

    test('plată la comerciant: suma nu e soldul, numele e după „la”', () {
      final n = parse('maib',
          'Achitare cu succes în sumă de 145 MDL la LINELLA 118 cu cardul ***1234. Sold disponibil: 9 000 MDL.',
          pkg: maib)!;
      expect(n.amount, -145.00);
      expect(n.currency, 'MDL');
      expect(n.merchant, 'LINELLA 118');
      expect(n.cardLast4, '1234');
      expect(n.description, n.merchant);
    });

    test('plată cu zecimale, fără sold', () {
      final n = parse('maib', 'Achitare cu succes în sumă de 81,63 MDL la KAUFLAND 1140', pkg: maib)!;
      expect(n.amount, -81.63);
      expect(n.merchant, 'KAUFLAND 1140');
    });

    test('transfer către un cont propriu = mutare între conturi', () {
      final n = parse('maib',
          'Transferul în sumă de 2500 MDL de pe cardul ***1234 către contul 22500000001 a fost procesat cu succes. Sold disponibil: 9 000 MDL.',
          pkg: maib)!;
      expect(n.amount, -2500.00);
      expect(n.cardLast4, '1234');
      expect(n.merchant, 'Transfer între conturile tale');
      expect(n.description, startsWith('A2A de iesire'));
    });

    test('transfer către alt card = trimis', () {
      final n = parse('maib',
          'Transferul în sumă de 500 MDL de pe cardul ***1234 către cardul ***9876 a fost procesat cu succes.',
          pkg: maib)!;
      expect(n.amount, -500.00);
      expect(n.merchant, 'Transfer trimis');
      expect(n.description, startsWith('P2P de iesire'));
    });

    test('transfer primit', () {
      final n = parse('maib', 'Transferul în sumă de 1500 MDL pe cardul ***1234 a fost primit cu succes.',
          pkg: maib)!;
      expect(n.amount, 1500.00);
      expect(n.merchant, 'Transfer primit');
      expect(n.description, startsWith('P2P de intrare'));
    });

    test('tranzacția respinsă este ignorată', () {
      expect(parse('maib', 'Achitare respinsă în sumă de 145 MDL la LINELLA 118', pkg: maib), isNull);
    });
  });
}
