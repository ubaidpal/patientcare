import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';

class AboutCard extends ConsumerWidget {
  const AboutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final year = DateTime.now().year;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset('assets/icon.png', width: 72, height: 72),
            ),
            const SizedBox(height: 12),
            Text(s.t('appName'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(s.t('appVersion')),
            const SizedBox(height: 12),
            const Text('App made by Ubaid Ullah Kareem Pal', textAlign: TextAlign.center),
            const SizedBox(height: 4),
            const Text('Contact: ubaidullahpal@gmail.com', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('All rights reserved © $year', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
