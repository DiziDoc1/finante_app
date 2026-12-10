import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'maib_statement_parser.dart';

/// Extrage toate cuvintele dintr-un PDF, cu pozițiile lor.
List<PdfWord> extractPdfWords(Uint8List bytes) {
  final doc = PdfDocument(inputBytes: bytes);
  try {
    final lines = PdfTextExtractor(doc).extractTextLines();
    final out = <PdfWord>[];
    for (final line in lines) {
      for (final w in line.wordCollection) {
        final t = w.text.trim();
        if (t.isEmpty) continue;
        out.add(PdfWord(line.pageIndex, w.bounds.left, w.bounds.top,
            w.bounds.right, t));
      }
    }
    return out;
  } finally {
    doc.dispose();
  }
}
