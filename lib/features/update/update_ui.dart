import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import 'update_service.dart';

class UpdateState {
  /// Versiunea nouă găsită pe GitHub (null = nu e sau nu s-a verificat încă).
  final ReleaseInfo? available;
  final bool checking;

  /// 0..1 cât timp se descarcă.
  final double? progress;
  final String? error;
  final DateTime? lastCheck;
  const UpdateState(
      {this.available, this.checking = false, this.progress, this.error, this.lastCheck});
}

class UpdateNotifier extends Notifier<UpdateState> {
  @override
  UpdateState build() => const UpdateState();

  /// Verifică GitHub. Erorile se arată doar la verificarea pornită manual.
  Future<void> check({bool manual = false}) async {
    if (state.checking || state.progress != null) return;
    state = UpdateState(available: state.available, checking: true, lastCheck: state.lastCheck);
    try {
      final r = await ref.read(updateServiceProvider).check();
      state = UpdateState(available: r, lastCheck: DateTime.now());
    } catch (e) {
      state = UpdateState(
          available: state.available, lastCheck: DateTime.now(), error: manual ? '$e' : null);
    }
  }

  /// Descarcă versiunea nouă și pornește instalarea. Întoarce eroarea, dacă
  /// a fost una.
  Future<String?> install() async {
    final r = state.available;
    if (r == null || state.progress != null) return null;
    final svc = ref.read(updateServiceProvider);
    state = UpdateState(available: r, progress: 0, lastCheck: state.lastCheck);
    try {
      final f = await svc.download(r,
          onProgress: (x) => state = UpdateState(available: r, progress: x, lastCheck: state.lastCheck));
      await svc.install(f);
      if (Platform.isWindows) {
        // Instalatorul înlocuiește fișierele aplicației și o repornește.
        await Future<void>.delayed(const Duration(seconds: 1));
        exit(0);
      }
      state = UpdateState(available: r, lastCheck: state.lastCheck);
      return null;
    } catch (e) {
      state = UpdateState(available: r, lastCheck: state.lastCheck, error: '$e');
      return '$e';
    }
  }
}

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());
final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(UpdateNotifier.new);

Future<void> _install(BuildContext context, WidgetRef ref) async {
  final err = await ref.read(updateProvider.notifier).install();
  if (err != null && context.mounted) showSnack(context, err, error: true);
}

/// Bara de sus care apare („se aprinde”) când pe GitHub e o versiune nouă.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final r = s.available;
    if (r == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(children: [
            Icon(Icons.system_update, color: scheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(tr.updateAvailable(r.version),
                  style: TextStyle(color: scheme.onPrimaryContainer)),
            ),
            FilledButton.icon(
              onPressed: s.progress != null ? null : () => _install(context, ref),
              icon: s.progress == null
                  ? const Icon(Icons.download)
                  : SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, value: s.progress)),
              label: Text(s.progress == null
                  ? tr.updateButton
                  : tr.updateDownloading((s.progress! * 100).round())),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Setări → Actualizări: versiunea instalată, verificare manuală și tokenul
/// GitHub (necesar doar cât timp depozitul e privat).
class UpdateSection extends ConsumerStatefulWidget {
  const UpdateSection({super.key});

  @override
  ConsumerState<UpdateSection> createState() => _UpdateSectionState();
}

class _UpdateSectionState extends ConsumerState<UpdateSection> {
  bool _hasToken = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await ref.read(updateServiceProvider).token();
    if (mounted) setState(() => _hasToken = t != null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(updateProvider);
    final String status;
    if (isStorePackaged) {
      status = tr.updateStoreManaged;
    } else if (currentBuild == 0) {
      status = tr.updateDevBuild;
    } else if (s.available != null) {
      status = tr.updateAvailable(s.available!.version);
    } else if (s.lastCheck != null && s.error == null) {
      status = tr.updateUpToDate;
    } else {
      status = '';
    }
    return SectionCard(
      title: tr.updateTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.updateCurrent(currentVersion)),
        if (status.isNotEmpty) Text(status),
        if (s.error != null)
          Text(s.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (selfUpdateSupported)
            FilledButton.tonalIcon(
              onPressed: s.checking ? null : () => ref.read(updateProvider.notifier).check(manual: true),
              icon: s.checking
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              label: Text(tr.updateCheckNow),
            ),
          if (s.available != null)
            FilledButton.icon(
              onPressed: s.progress != null ? null : () => _install(context, ref),
              icon: const Icon(Icons.download),
              label: Text(tr.updateButton),
            ),
        ]),
        if (selfUpdateSupported) ...[
          const SizedBox(height: 12),
          Row(children: [
            Icon(_hasToken ? Icons.key : Icons.key_off, color: _hasToken ? Colors.green : null),
            const SizedBox(width: 8),
            Expanded(child: Text(tr.updateTokenLabel)),
            if (_hasToken)
              TextButton(
                onPressed: () async {
                  await ref.read(updateServiceProvider).setToken(null);
                  await _load();
                },
                child: Text(tr.delete),
              ),
            TextButton(
              onPressed: () async {
                final c = TextEditingController();
                final v = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr.updateTokenLabel),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(tr.updateTokenHelp),
                      TextField(
                        controller: c,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: 'github_pat_…'),
                      ),
                    ]),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr.save)),
                    ],
                  ),
                );
                if (v != null && v.trim().isNotEmpty) {
                  await ref.read(updateServiceProvider).setToken(v);
                  await _load();
                  await ref.read(updateProvider.notifier).check(manual: true);
                }
              },
              child: Text(_hasToken ? tr.change : tr.add),
            ),
          ]),
        ],
      ]),
    );
  }
}
