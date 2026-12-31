import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/file_bytes.dart';
import '../../core/platform/file_out.dart';
import '../../core/security/pin_hasher.dart';
import '../../shared/credits.dart';
import '../../shared/save_feedback.dart';
import '../../state/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _password = TextEditingController();
  final _pin = TextEditingController();
  final _pinConfirm = TextEditingController();
  String? _message;
  bool _lockEnabled = false;
  bool _biometricsEnabled = false;
  bool _biometricsAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadLockState();
  }

  Future<void> _loadLockState() async {
    final repo = ref.read(repositoryProvider);
    final lockEnabled = await repo.setting('lock_enabled') == '1';
    final biometricsEnabled = await repo.setting('biometrics_enabled') == '1';
    final available = await ref.read(biometricProvider).isAvailable;
    if (!mounted) return;
    setState(() {
      _lockEnabled = lockEnabled;
      _biometricsEnabled = biometricsEnabled;
      _biometricsAvailable = available;
    });
  }

  Future<void> _backup() async {
    final s = ref.read(stringsProvider);
    if (_password.text.trim().length < 8) {
      setState(() => _message = s.t('passwordShort'));
      return;
    }
    final payload = await SaveFeedback.run(
      context,
      () => ref.read(backupServiceProvider).createEncryptedBackup(_password.text.trim()),
    );
    await shareBytes(
      fileName: 'patientcare-backup.pcbk',
      bytes: Uint8List.fromList(utf8.encode(payload)),
      mimeType: 'application/octet-stream',
    );
    setState(() => _message = s.t('backupSuccess'));
  }

  Future<void> _restore() async {
    final s = ref.read(stringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(s.t('restoreConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.t('restore'))),
        ],
      ),
    );
    if (confirmed != true) return;
    final picked = await FilePicker.platform.pickFiles(withData: true, withReadStream: true);
    if (picked == null || picked.files.isEmpty) return;
    final bytes = await readPickedFile(picked.files.first);
    if (bytes == null || bytes.isEmpty) {
      setState(() => _message = s.t('invalidBackup'));
      return;
    }
    if (!mounted) return;
    try {
      final payload = utf8.decode(bytes, allowMalformed: false);
      await SaveFeedback.run(
        context,
        () => ref.read(backupServiceProvider).restoreEncryptedBackup(payload, _password.text.trim()),
      );
      refreshData(ref);
      setState(() => _message = s.t('restoreSuccess'));
    } catch (_) {
      setState(() => _message = s.t('invalidBackup'));
    }
  }

  Future<void> _enableLock() async {
    final s = ref.read(stringsProvider);
    final pin = _pin.text.trim();
    if (pin.length < 4 || pin.length > 8 || int.tryParse(pin) == null) {
      setState(() => _message = s.t('pinShort'));
      return;
    }
    if (pin != _pinConfirm.text.trim()) {
      setState(() => _message = s.t('pinMismatch'));
      return;
    }
    final available = await ref.read(biometricProvider).isAvailable;
    if (!mounted) return;
    await SaveFeedback.run(context, () async {
      final hash = await PinHasher.hash(pin);
      await ref.read(repositoryProvider).setSetting('pin_hash', hash);
      await ref.read(repositoryProvider).setSetting('lock_enabled', '1');
      if (available) {
        await ref.read(repositoryProvider).setSetting('biometrics_enabled', '1');
      }
    });
    await _loadLockState();
    setState(() => _message = s.t('saved'));
  }

  Future<void> _setBiometrics(bool value) async {
    final s = ref.read(stringsProvider);
    if (!_lockEnabled) {
      setState(() => _message = s.t('enableLockFirst'));
      return;
    }
    if (value) {
      if (!_biometricsAvailable) {
        setState(() => _message = s.t('biometricUnavailable'));
        return;
      }
      final ok = await ref.read(biometricProvider).authenticate(s.t('biometricReason'));
      if (!ok) return;
    }
    await ref.read(repositoryProvider).setSetting('biometrics_enabled', value ? '1' : '0');
    if (!mounted) return;
    setState(() {
      _biometricsEnabled = value;
      _message = s.t('saved');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final locale = ref.watch(localeCodeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('privacyBanner')),
          const SizedBox(height: 8),
          Text(s.t('backupWarning')),
          const SizedBox(height: 8),
          Text(s.t('backupIncludesFiles')),
          const SizedBox(height: 8),
          Text(s.t('huaweiNote')),
          const SizedBox(height: 16),
          Text(s.t('language'), style: Theme.of(context).textTheme.titleMedium),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'en', label: Text(s.t('english'))),
              ButtonSegment(value: 'ur', label: Text(s.t('urdu'))),
            ],
            selected: {locale},
            onSelectionChanged: (value) => ref.read(localeCodeProvider.notifier).setLocale(value.first),
          ),
          const SizedBox(height: 16),
          Text(s.t('appLock'), style: Theme.of(context).textTheme.titleMedium),
          TextField(controller: _pin, obscureText: true, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('pin'))),
          const SizedBox(height: 8),
          TextField(controller: _pinConfirm, obscureText: true, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('confirmPin'))),
          const SizedBox(height: 8),
          FilledButton(onPressed: _enableLock, child: Text(s.t('enableLock'))),
          TextButton(
            onPressed: () async {
              await ref.read(repositoryProvider).setSetting('lock_enabled', '0');
              await ref.read(repositoryProvider).setSetting('biometrics_enabled', '0');
              await _loadLockState();
              setState(() => _message = s.t('saved'));
            },
            child: Text(s.t('disableLock')),
          ),
          SwitchListTile(
            title: Text(s.t('enableBiometrics')),
            subtitle: _biometricsAvailable ? null : Text(s.t('biometricUnavailable')),
            value: _biometricsEnabled,
            onChanged: _setBiometrics,
          ),
          FilledButton.tonal(
            onPressed: () {
              if (!_lockEnabled) {
                setState(() => _message = s.t('enableLockFirst'));
                return;
              }
              ref.read(lockedProvider.notifier).lock();
            },
            child: Text(s.t('lockNow')),
          ),
          const Divider(height: 32),
          Text(s.t('backup'), style: Theme.of(context).textTheme.titleMedium),
          TextField(controller: _password, obscureText: true, decoration: InputDecoration(labelText: s.t('backupPassword'))),
          const SizedBox(height: 8),
          FilledButton(onPressed: _backup, child: Text(s.t('createBackup'))),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _restore, child: Text(s.t('restoreBackup'))),
          if (_message != null) ...[const SizedBox(height: 12), Text(_message!)],
          const Divider(height: 32),
          Text(s.t('about'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Center(child: Image.asset('assets/icon.png', width: 72, height: 72)),
          const SizedBox(height: 12),
          const AppCredits(),
        ],
      ),
    );
  }
}
