import 'dart:typed_data';
import 'dart:ui';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Un rând din extrasul sintetic.
class FakeRow {
  final String date;
  final String processed;
  final List<String> descLines;
  final String amount; // ex. "-82.00"
  final String currency;
  final String? out;
  final String? inn;
  final String? fee;
  final String balance;

  /// Restul descrierii trece pe pagina următoare (sub antet), ca în extrasul
  /// real când rândul cade la sfârșitul paginii.
  final bool splitAcrossPages;
  const FakeRow(this.date, this.processed, this.descLines, this.amount, this.currency,
      {this.out, this.inn, this.fee, required this.balance, this.splitAcrossPages = false});
}

/// O plată „în procesare” (tabelul de la final): o singură dată, fără sold.
class FakePending {
  final String date;
  final List<String> descLines;
  final String amount;
  final String currency;
  final String out;
  const FakePending(this.date, this.descLines, this.amount, this.currency, this.out);
}

double _num(String? s) => s == null ? 0 : double.parse(s.replaceAll(' ', ''));

String _fmt(double v) {
  final s = v.toStringAsFixed(2);
  final parts = s.split('.');
  final buf = StringBuffer();
  final digits = parts[0];
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return '$buf.${parts[1]}';
}

/// Generează un PDF cu aceeași structură ca extrasul maib (date fictive),
/// ca testele să nu depindă de un extras real. Ca în extrasul real, suma
/// din „ieșiri”/„intrări” include comisionul, iar antetul are „Total
/// ieșiri/intrări” (calculate din rânduri, dacă nu sunt date explicit).
Uint8List buildFakeMaibStatement({
  required List<FakeRow> accountRows,
  required List<FakeRow> cardRows,
  List<FakePending> pendingRows = const [],
  String card = '539702******1234',
  int rowsPerPage = 12,
  String? totalOut,
  String? totalIn,
}) {
  final rowsAll = [...accountRows, ...cardRows];
  totalOut ??= _fmt(rowsAll.fold(0.0, (a, r) => a + _num(r.out)));
  totalIn ??= _fmt(rowsAll.fold(0.0, (a, r) => a + _num(r.inn)));
  final doc = PdfDocument();
  final font = PdfStandardFont(PdfFontFamily.helvetica, 8);
  final bold = PdfStandardFont(PdfFontFamily.helvetica, 8, style: PdfFontStyle.bold);
  final right = PdfStringFormat(alignment: PdfTextAlignment.right);

  late PdfGraphics g;
  var y = 0.0;
  var pageNo = 0;

  void text(String s, double x, double w, {bool alignRight = false, PdfFont? f}) {
    g.drawString(s, f ?? font,
        bounds: Rect.fromLTWH(x, y, w, 10), format: alignRight ? right : null);
  }

  void header() {
    text('Data', 10, 40);
    text('Data', 60, 40);
    text('Suma in valuta', 245, 80);
    text('Suma in valuta contului', 360, 120);
    y += 5;
    text('Descrierea operatiunii', 120, 100);
    y += 5;
    text('tranzactiei', 10, 40);
    text('procesarii', 60, 40);
    text('tranzactiei', 245, 80);
    text('iesiri', 330, 40);
    text('intrari', 380, 40);
    text('comision', 430, 40);
    text('sold dupa', 470, 40);
    y += 16;
  }

  void newPage() {
    if (pageNo > 0) {
      y = 760;
      text('$pageNo din 9', 250, 60);
    }
    final page = doc.pages.add();
    g = page.graphics;
    pageNo++;
    y = 20;
    if (pageNo == 1) {
      text('Codul bancii: AGRNMD2X', 10, 200);
      text('EXTRAS DE CONT', 220, 120, f: bold);
      text('Client: TEST TESTOVICI', 360, 150);
      y += 12;
      text('MD 2012 Republica Moldova', 10, 200);
      text('01.11.2026 - 30.11.2026', 220, 120);
      text('Numar cont: 11112222333', 360, 150);
      y += 12;
      text('Telefon 1313, e-mail info@maib.md', 10, 200);
      text('Valuta contului: MDL', 360, 150);
      y += 12;
      text('Sold initial:', 360, 80);
      text('1 000.00', 440, 60, alignRight: true);
      y += 12;
      text('Total iesiri: $totalOut', 360, 150);
      y += 12;
      text('Total intrari: $totalIn', 360, 150);
      y += 30;
    }
    header();
  }

  var count = 0;
  void row(FakeRow r) {
    if (count > 0 && count % rowsPerPage == 0) newPage();
    count++;
    text(r.date, 10, 50);
    text(r.processed, 60, 50);
    text(r.descLines.first, 120, 120);
    text('${r.amount} ${r.currency}', 230, 90, alignRight: true);
    if (r.out != null) text(r.out!, 320, 40, alignRight: true);
    if (r.inn != null) text(r.inn!, 370, 45, alignRight: true);
    if (r.fee != null) text(r.fee!, 425, 40, alignRight: true);
    text(r.balance, 470, 60, alignRight: true);
    if (r.splitAcrossPages) {
      newPage();
      count = 0;
      y -= 9;
    }
    for (final l in r.descLines.skip(1)) {
      y += 9;
      text(l, 120, 120);
    }
    y += 14;
  }

  newPage();
  text('#Cont', 10, 30, f: bold);
  text('11112222333', 50, 60, f: bold);
  text('TEST T.', 120, 60, f: bold);
  y += 14;
  accountRows.forEach(row);
  text('#Cardul', 10, 30, f: bold);
  text(card, 50, 80, f: bold);
  y += 14;
  cardRows.forEach(row);
  if (pendingRows.isNotEmpty) {
    y += 10;
    text('Tranzactii in procesare #Cardul', 10, 150, f: bold);
    text(card, 170, 80, f: bold);
    y += 14;
    for (final p in pendingRows) {
      text(p.date, 10, 50);
      text(p.descLines.first, 120, 120);
      text('${p.amount} ${p.currency}', 230, 90, alignRight: true);
      text(p.out, 320, 40, alignRight: true);
      for (final l in p.descLines.skip(1)) {
        y += 9;
        text(l, 120, 120);
      }
      y += 14;
    }
  }
  y += 20;
  text('Sfarsitul extrasului de cont', 300, 150);

  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

/// Extrasul folosit în teste: acoperă descrieri pe mai multe rânduri,
/// sume cu separator de mii, valută străină, comision și secțiunile
/// cont/card.
Uint8List sampleStatement() => buildFakeMaibStatement(
      accountRows: const [
        FakeRow('2026-11-02', '2026-11-02', ['Transfer Retragere', 'Cashback'], '7.70', 'MDL',
            inn: '7.70', balance: '1 007.70'),
        FakeRow('2026-11-03', '2026-11-03', ['A2A de intrare pe cardul', '539702***1234'],
            '3 000.00', 'MDL',
            inn: '3 000.00', balance: '4 007.70'),
        FakeRow('2026-11-08', '2026-11-08', ['Achitare Credit Restant'], '-399.43', 'MDL',
            out: '399.43', balance: '3 608.27'),
        FakeRow('2026-11-08', '2026-11-08', ['Achitare Penalitate PD PS'], '-1.44', 'MDL',
            out: '1.44', balance: '3 606.83'),
        FakeRow('2026-11-12', '2026-11-12', ['P2P de iesire de pe cardul', '539702***1234'],
            '-500.00', 'MDL',
            out: '500.00', balance: '3 106.83'),
        FakeRow('2026-11-18', '2026-11-18', ['Achitare prin QR MIA', 'Exemplu Design S.r.l.'],
            '-930.00', 'MDL',
            out: '930.00', balance: '2 176.83'),
      ],
      cardRows: const [
        FakeRow('2026-11-02', '2026-11-03', ['Spotify P48BD8B581'], '-5.49', 'USD',
            out: '100.14', balance: '2 076.69'),
        FakeRow('2026-11-04', '2026-11-05', ['LINELLA 118'], '-82.00', 'MDL',
            out: '82.00', balance: '1 994.69'),
        FakeRow('2026-11-04', '2026-11-05', ['LINELLA 118'], '-61.45', 'MDL',
            out: '61.45', balance: '1 933.24'),
        FakeRow('2026-11-09', '2026-11-10', ['NOW OIL RETAIL SRL'], '-129.00', 'MDL',
            out: '129.00', balance: '1 804.24'),
        FakeRow('2026-11-10', '2026-11-11', ['ATM MAIB REC C', 'TANASE 2'], '-50.00', 'EUR',
            out: '1 030.20', fee: '10.20', balance: '774.04'),
        FakeRow('2026-11-12', '2026-11-13', ['Grill Zona'], '-210.00', 'MDL',
            out: '210.00', balance: '564.04'),
        FakeRow('2026-11-14', '2026-11-15', ['KAUFLAND 1140 C(51)'], '-35.80', 'MDL',
            out: '35.80', balance: '528.24'),
        FakeRow('2026-11-18', '2026-11-19', ['MAIB AUTOSPALATORIE', 'MO'], '-50.00', 'MDL',
            out: '50.00', balance: '478.24'),
        FakeRow('2026-11-21', '2026-11-22', ['ROMPETROL PECO 86'], '-600.00', 'MDL',
            out: '600.00', balance: '-121.76'),
        FakeRow('2026-11-24', '2026-11-25', ['LIBRARIUS 304'], '-75.00', 'MDL',
            out: '75.00', balance: '-196.76'),
        FakeRow('2026-11-25', '2026-11-26', ['BROMAN BARBERSHOP'], '-400.00', 'MDL',
            out: '400.00', balance: '-596.76'),
        FakeRow('2026-11-26', '2026-11-27', ['GOOGLE*TELEGRAM'], '-5.00', 'USD',
            out: '91.35', balance: '-688.11'),
      ],
    );
