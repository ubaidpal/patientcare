import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';

class SaveFeedback {
  static Future<T> run<T>(BuildContext context, Future<T> Function() action) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    var saved = false;
    entry = OverlayEntry(
      builder: (context) => _SaveOverlay(saved: saved),
    );
    overlay.insert(entry);
    try {
      final result = await action();
      if (result != false) {
        saved = true;
        entry.markNeedsBuild();
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
      return result;
    } finally {
      entry.remove();
    }
  }
}

class _SaveOverlay extends ConsumerStatefulWidget {
  const _SaveOverlay({required this.saved});

  final bool saved;

  @override
  ConsumerState<_SaveOverlay> createState() => _SaveOverlayState();
}

class _SaveOverlayState extends ConsumerState<_SaveOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Material(
      color: Colors.black54,
      child: Center(
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.04).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
          child: Container(
            width: 220,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: widget.saved
                      ? const Icon(Icons.check_circle, key: ValueKey('saved'), color: Color(0xFF0F766E), size: 48)
                      : const SizedBox(
                          key: ValueKey('saving'),
                          width: 42,
                          height: 42,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                ),
                const SizedBox(height: 12),
                Text(widget.saved ? s.t('saved') : s.t('savingData'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
