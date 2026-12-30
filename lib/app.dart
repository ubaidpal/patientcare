import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/lock/lock_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/main_shell.dart';
import 'state/providers.dart';

class PatientCareApp extends ConsumerWidget {
  const PatientCareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeCode = ref.watch(localeCodeProvider);
    final locked = ref.watch(lockedProvider);
    final s = ref.watch(stringsProvider);
    Intl.defaultLocale = localeCode;
    return MaterialApp(
      title: s.t('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: Locale(localeCode),
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      onGenerateRoute: (settings) {
        if (settings.name == '/settings') {
          return MaterialPageRoute(builder: (_) => const SettingsScreen());
        }
        return MaterialPageRoute(builder: (_) => locked ? const LockScreen() : const MainShell());
      },
      home: locked ? const LockScreen() : const MainShell(),
    );
  }
}
