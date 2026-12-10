import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../transactions/transaction_edit_sheet.dart';
import 'receipt_parser.dart';

/// Recunoașterea textului (ML Kit) rulează pe telefon, fără internet. Modulul
/// vine din Google Play Services (descărcat o dată), nu e inclus în APK.
/// Pe PC nu există, acolo plățile cash se adaugă manual.
bool get receiptScanSupported => Platform.isAndroid || Platform.isIOS;

/// Fotografiază un bon (sau eticheta unui produs), citește textul și deschide
/// editorul cu comerciantul, suma, data și produsele completate. Utilizatorul
/// verifică și apasă Salvează.
Future<void> scanReceipt(BuildContext context, WidgetRef ref,
    {ImageSource source = ImageSource.camera}) async {
  final photo = await ImagePicker()
      .pickImage(source: source, imageQuality: 90, maxWidth: 2400, maxHeight: 2400);
  if (photo == null || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(children: [
        const CircularProgressIndicator(),
        const SizedBox(width: 20),
        Expanded(child: Text(tr.receiptReading)),
      ]),
    ),
  );
  String text;
  try {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(photo.path));
      text = receiptRows([
        for (final b in result.blocks)
          for (final l in b.lines) (l.text, l.boundingBox),
      ]);
    } finally {
      await recognizer.close();
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      // Modulul vine din Google Play Services; prima dată poate fi încă în
      // curs de descărcare.
      final downloading = RegExp('download|optional module|unavailable', caseSensitive: false)
          .hasMatch('$e');
      showSnack(context, downloading ? tr.receiptModuleDownloading : tr.receiptError('$e'),
          error: true);
    }
    return;
  }
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();

  final r = ReceiptParser().parse(text);
  if (r.isEmpty) {
    showSnack(context, tr.receiptNothingFound, error: true);
    return;
  }

  String? categoryId;
  if (r.merchant != null || r.items.isNotEmpty) {
    final cat = await ref.read(dbProvider).categorizer();
    categoryId = cat.categorize(
        description: [?r.merchant, ...r.items].join(' '),
        merchant: r.merchant,
        amount: -(r.total ?? 1));
  }
  if (!context.mounted) return;
  showSnack(context, r.total == null ? tr.receiptNoTotal : tr.receiptCheck);
  await showTransactionEditor(
    context,
    ref,
    null,
    draft: TxnDraft(
      merchant: r.merchant ?? (r.items.isEmpty ? null : r.items.first),
      amount: r.total,
      date: r.date,
      categoryId: categoryId,
      note: r.items.isEmpty ? null : tr.receiptNote(r.items.take(8).join(', ')),
    ),
  );
}

/// Pune pe același rând bucățile de text aflate la aceeași înălțime pe bon
/// (ex. „TOTAL” în stânga și suma în dreapta), ordonate de la stânga la
/// dreapta. OCR-ul le întoarce adesea în blocuri separate (coloane).
String receiptRows(List<(String, Rect)> lines) {
  final sorted = [...lines]..sort((a, b) => a.$2.center.dy.compareTo(b.$2.center.dy));
  final rows = <List<(String, Rect)>>[];
  for (final l in sorted) {
    final last = rows.isEmpty ? null : rows.last;
    final ref = last?.first.$2;
    if (ref != null && (l.$2.center.dy - ref.center.dy).abs() < ref.height * 0.6) {
      last!.add(l);
    } else {
      rows.add([l]);
    }
  }
  return [
    for (final row in rows)
      (row..sort((a, b) => a.$2.left.compareTo(b.$2.left))).map((e) => e.$1).join('  '),
  ].join('\n');
}
