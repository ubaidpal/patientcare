import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../state/providers.dart';

class AppCredits extends ConsumerWidget {
  const AppCredits({super.key, this.compact = false, this.light = false});

  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final color = light ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final muted = light ? Colors.white70 : Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          '${s.t('madeBy')} ${AppInfo.developer}',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          '${s.t('contact')}: ${AppInfo.contact}',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 4),
        Text(
          '${s.t('allRightsReserved')} © ${AppInfo.year}',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: TextStyle(color: muted),
        ),
        if (!compact) ...[
          const SizedBox(height: 4),
          Text('${s.t('version')} ${AppInfo.version}', style: TextStyle(color: muted)),
        ],
      ],
    );
  }
}
