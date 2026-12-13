import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';

/// Alege unul sau mai multe extrase PDF și le importă.
Future<void> pickAndImportStatement(BuildContext context, WidgetRef ref) async {
  final files = await FilePicker.pickFiles(
    dialogTitle: tr.pickStatement,
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (files.isEmpty || !context.mounted) return;

  final importer = ref.read(importServiceProvider);
  var added = 0, skipped = 0, merged = 0, duplicates = 0, ownTransfers = 0;
  DateTime? newest; // ultima zi acoperită de extrasele importate
  final messages = <String>[];
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(children: [
        CircularProgressIndicator(),
        SizedBox(width: 20),
        Expanded(child: Text(tr.importing)),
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
        duplicates += r.duplicatesRemoved;
        ownTransfers += r.ownTransfers;
        final period = r.periodStart != null && r.periodEnd != null
            ? '${dateShort(r.periodStart!)} – ${dateShort(r.periodEnd!)}'
            : f.name;
        messages.add(tr.importFileResult(period, r.added, r.skippedDuplicates));
        final last = r.periodEnd ??
            (r.added + r.skippedDuplicates > 0 ? await _latest(ref) : null);
        if (last != null && (newest == null || last.isAfter(newest))) newest = last;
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
  // Datele importate pot fi din luni trecute: deschidem luna lor, altfel
  // ecranele (filtrate pe luna curentă) par goale.
  if (newest != null) ref.read(selectedMonthProvider.notifier).set(newest);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr.importDone),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr.importNew(added)),
            Text(tr.importSkipped(skipped)),
            if (merged > 0) Text(tr.importMerged(merged)),
            if (duplicates > 0) Text(tr.importDuplicatesRemoved(duplicates)),
            if (ownTransfers > 0) Text(tr.importOwnTransfers(ownTransfers)),
            if (newest != null) ...[
              const SizedBox(height: 8),
              Text(tr.movedToMonth(monthYear(newest)),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 12),
            for (final m in messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(m, style: Theme.of(ctx).textTheme.bodySmall),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.ok))],
    ),
  );
  if (added > 0 && context.mounted) {
    showSnack(context, tr.addedTxns(added));
  }
}

Future<DateTime?> _latest(WidgetRef ref) => ref.read(dbProvider).latestTransactionDate();
