import 'package:finante_app/features/categories/categorizer.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/import/maib_statement_parser.dart';
import 'package:finante_app/features/import/pdf_words.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_maib_pdf.dart';

void main() {
  late ParsedStatement st;

  setUpAll(() {
    st = MaibStatementParser().parse(extractPdfWords(sampleStatement()));
  });

  test('citește antetul extrasului', () {
    expect(st.accountCurrency, 'MDL');
    expect(st.accountNumber, '11112222333');
    expect(st.periodStart, DateTime(2026, 11, 1));
    expect(st.periodEnd, DateTime(2026, 11, 30));
    expect(st.warnings, isEmpty);
  });

  test('găsește toate rândurile, inclusiv pe pagina a doua, plus comisionul', () {
    // 6 cont + 12 card + 1 rând separat pentru comision
    expect(st.transactions.length, 19);
    expect(st.transactions.where((t) => t.section == 'account').length, 6);
    expect(st.transactions.where((t) => t.section == 'card').length, 13);
  });

  test('descrieri pe mai multe rânduri și sume cu separator de mii', () {
    final cashback = st.transactions.first;
    expect(cashback.description, 'Transfer Retragere\nCashback');
    expect(cashback.amount, 7.70);
    expect(cashback.merchant, 'Cashback maib');

    final a2a = st.transactions[1];
    expect(a2a.amount, 3000.00);
    expect(a2a.merchant, 'Transfer între conturile tale');
    expect(a2a.cardLast4, '1234');

    final qr = st.transactions.firstWhere((t) => t.description.contains('QR MIA'));
    expect(qr.amount, -930.00);
    expect(qr.merchant, 'Exemplu Design');
  });

  test('cifrele din descriere nu se confundă cu suma (LINELLA 118)', () {
    final linella = st.transactions.where((t) => t.merchant == 'Linella').toList();
    expect(linella.map((t) => t.amount), [-82.00, -61.45]);
    expect(linella.first.cardLast4, '1234');
  });

  test('valută străină: suma în lei din coloana ieșiri', () {
    final spotify = st.transactions.firstWhere((t) => t.merchant == 'Spotify');
    expect(spotify.amount, -100.14);
    expect(spotify.originalAmount, -5.49);
    expect(spotify.originalCurrency, 'USD');
  });

  test('comisionul devine o tranzacție separată', () {
    final atm = st.transactions.firstWhere((t) => t.merchant == 'Retragere numerar ATM');
    expect(atm.amount, -1020.00);
    final fee = st.transactions.firstWhere((t) => t.merchant == 'Comision bancar');
    expect(fee.amount, -10.20);
    expect(fee.originalCurrency, 'MDL');
    expect(fee.balanceAfter, 774.04);
  });

  test('soldurile negative și totalurile', () {
    expect(st.transactions.last.balanceAfter, -688.11);
    final out = st.transactions.where((t) => t.amount < 0).fold<double>(0, (a, t) => a - t.amount);
    expect(out, closeTo(4695.81, 0.001));
  });

  test('hash-ul e stabil și unic per rând', () {
    final again = MaibStatementParser().parse(extractPdfWords(sampleStatement()));
    expect(again.transactions.map((t) => t.hash), st.transactions.map((t) => t.hash));
    expect(st.transactions.map((t) => t.hash).toSet().length, st.transactions.length);
  });

  test('categorizarea implicită a rândurilor din extras', () {
    final c = Categorizer.defaults();
    String cat(String merchant) {
      final t = st.transactions.firstWhere((x) => x.merchant == merchant);
      return c.categorize(description: t.description, merchant: t.merchant, amount: t.amount);
    }

    expect(cat('Cashback maib'), Cat.income);
    expect(cat('Transfer între conturile tale'), Cat.transfer);
    expect(cat('Transfer trimis'), Cat.sent);
    expect(cat('Credit maib'), Cat.credit);
    expect(cat('Spotify'), Cat.streaming);
    expect(cat('Linella'), Cat.food);
    expect(cat('Now Oil'), Cat.fuel);
    expect(cat('Rompetrol'), Cat.fuel);
    expect(cat('Retragere numerar ATM'), Cat.cash);
    expect(cat('Comision bancar'), Cat.credit);
    expect(cat('Grill Zona'), Cat.restaurants);
    expect(cat('Kaufland'), Cat.food);
    expect(cat('Maib Autospalatorie'), Cat.carService);
    expect(cat('Librarius'), Cat.shopping);
    expect(cat('Broman Barbershop'), Cat.care);
    expect(cat('Telegram'), Cat.streaming);
    expect(cat('Exemplu Design'), Cat.other);
  });

  test('respinge un PDF care nu e extras maib', () {
    expect(
      () => MaibStatementParser().parse(const [PdfWord(0, 10, 10, 50, 'Factura')]),
      throwsA(isA<StatementFormatException>()),
    );
  });
}
