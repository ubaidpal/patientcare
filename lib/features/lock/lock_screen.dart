import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/security/pin_hasher.dart';
import '../../state/providers.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pin = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    final enabled = await ref.read(repositoryProvider).setting('biometrics_enabled');
    if (enabled != '1') return;
    final ok = await ref.read(biometricProvider).authenticate(ref.read(stringsProvider).t('biometricReason'));
    if (ok && mounted) {
      ref.read(lockedProvider.notifier).unlock();
    }
  }

  Future<void> _unlock() async {
    final stored = await ref.read(repositoryProvider).setting('pin_hash');
    if (stored == null) {
      ref.read(lockedProvider.notifier).unlock();
      return;
    }
    final ok = await PinHasher.verify(_pin.text.trim(), stored);
    if (!ok) {
      setState(() => _error = ref.read(stringsProvider).t('wrongPin'));
      return;
    }
    ref.read(lockedProvider.notifier).unlock();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 12),
                Text(s.t('appName'), style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                TextField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('enterPin'), errorText: _error),
                  onSubmitted: (_) => _unlock(),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _unlock, child: Text(s.t('unlock'))),
                TextButton(onPressed: _tryBiometric, child: Text(s.t('enableBiometrics'))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
