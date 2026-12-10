import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import 'update_service.dart';

/// Checks once per launch for a newer release and offers to install it.
class UpdateGate extends StatefulWidget {
  final Widget child;
  const UpdateGate({super.key, required this.child});

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  @override
  void initState() {
    super.initState();
    if (autoCheckEnabled) {
      // Let the first screen settle before talking to the network.
      Timer(const Duration(seconds: 3), _check);
    }
  }

  Future<void> _check() async {
    try {
      final installed = await installedVersion();
      final update = await UpdateService().availableUpdate(installed);
      if (update == null || !mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tr.updateAvailable(update.label)),
          content: Text('${tr.updateYourVersion('$installed')}\n\n${tr.updateDialogBody}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr.updateLater)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr.updateNow)),
          ],
        ),
      );
      if (ok == true && mounted) await runUpdate(context, update);
    } catch (_) {
      // Offline or GitHub unreachable: try again next launch.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Downloads [update] with a progress dialog and starts the installer.
Future<void> runUpdate(BuildContext context, AppRelease update) async {
  final progress = ValueNotifier<double?>(null);
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(tr.updateDownloading),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, v, _) => Column(mainAxisSize: MainAxisSize.min, children: [
            LinearProgressIndicator(value: v),
            const SizedBox(height: 8),
            Text(v == null ? '' : '${(v * 100).round()}%'),
          ]),
        ),
      ),
    ),
  );
  File? file;
  try {
    file = await UpdateService().download(update, onProgress: (v) => progress.value = v);
    navigator.pop();
    final r = await startInstall(file);
    messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 8),
      content: Text(r == InstallStart.needsPermission ? tr.updateAllowInstall : tr.updateInstalling),
    ));
  } catch (e) {
    if (navigator.canPop()) navigator.pop();
    final downloaded = file;
    if (e is WrongSignerException && Platform.isWindows && downloaded != null && context.mounted) {
      // Versiunea instalată nu e semnată la fel (ex. o compilare locală de
      // test): nu rulăm automat installerul, dar îl arătăm ca să-l poți rula.
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tr.updateManualTitle),
          content: Text(tr.updateManualBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr.updateLater)),
            FilledButton.icon(
              onPressed: () {
                Process.start('explorer.exe', ['/select,', downloaded.path]);
                Navigator.pop(c);
              },
              icon: const Icon(Icons.folder_open),
              label: Text(tr.updateShowInstaller),
            ),
          ],
        ),
      );
      return;
    }
    messenger.showSnackBar(SnackBar(
        content: Text(e is WrongSignerException ? tr.updateWrongSigner : tr.updateFailed('$e'))));
  } finally {
    progress.dispose();
  }
}

/// Settings card: installed version and a manual "check for updates" button.
class UpdateSection extends StatefulWidget {
  const UpdateSection({super.key});

  @override
  State<UpdateSection> createState() => _UpdateSectionState();
}

class _UpdateSectionState extends State<UpdateSection> {
  InstalledVersion? _installed;
  AppRelease? _update;
  bool _checking = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    installedVersion().then((v) {
      if (mounted) setState(() => _installed = v);
    }, onError: (Object _) {
      // Version unknown (e.g. in widget tests): the button still works.
    });
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _status = null;
      _update = null;
    });
    try {
      final installed = _installed ?? await installedVersion();
      final update = await UpdateService().availableUpdate(installed);
      setState(() {
        _update = update;
        _status = update == null ? tr.updateUpToDate : tr.updateAvailable(update.label);
      });
    } catch (e) {
      setState(() => _status = tr.updateFailed('$e'));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: tr.updateTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr.updateInstalled(_installed?.toString() ?? '…')),
        if (_status != null) ...[
          const SizedBox(height: 8),
          Text(_status!),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: _checking ? null : _check,
            icon: _checking
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            label: Text(_checking ? tr.updateChecking : tr.updateCheck),
          ),
          if (_update != null)
            FilledButton.icon(
              onPressed: () => runUpdate(context, _update!),
              icon: const Icon(Icons.system_update),
              label: Text(tr.updateNow),
            ),
        ]),
      ]),
    );
  }
}
