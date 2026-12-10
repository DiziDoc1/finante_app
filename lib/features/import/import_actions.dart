import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';

/// Alege unul sau mai multe extrase PDF și le importă.
Future<void> pickAndImportStatement(BuildContext context, WidgetRef ref) async {
  final files = await FilePicker.pickFiles(
    dialogTitle: 'Alege extrasul maib (PDF)',
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (files.isEmpty || !context.mounted) return;

  final importer = ref.read(importServiceProvider);
  var added = 0, skipped = 0, merged = 0;
  final messages = <String>[];
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(children: [
        CircularProgressIndicator(),
        SizedBox(width: 20),
        Expanded(child: Text('Se importă extrasul…')),
      ]),
    ),
  );
  try {
    for (final f in files) {
      try {
        final bytes = await f.xFile.readAsBytes();
        final r = await importer.importMaibPdf(bytes);
        added += r.added;
        skipped += r.skippedDuplicates;
        merged += r.mergedWithNotifications;
        final period = r.periodStart != null && r.periodEnd != null
            ? '${dateShort(r.periodStart!)} – ${dateShort(r.periodEnd!)}'
            : f.name;
        messages.add('$period: ${r.added} noi, ${r.skippedDuplicates} existente');
        messages.addAll(r.warnings);
      } catch (e) {
        messages.add('${f.name}: $e');
      }
    }
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
  if (!isDesktop) {
    // Trimite imediat pe PC.
    ref.read(backgroundProvider).syncNow();
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Import terminat'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tranzacții noi: $added'),
            Text('Deja existente (ignorate): $skipped'),
            if (merged > 0) Text('Înlocuite din notificări: $merged'),
            const SizedBox(height: 12),
            for (final m in messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(m, style: Theme.of(ctx).textTheme.bodySmall),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ),
  );
  if (added > 0 && context.mounted) {
    showSnack(context, 'Am adăugat $added tranzacții.');
  }
}
