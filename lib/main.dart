import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/notifications/notification_service.dart';
import 'features/splash/splash_screen.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootstrapApp());
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  ProviderContainer? _container;
  String _status = 'Loading PatientCare';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final started = DateTime.now();
    setState(() => _status = 'Opening local records');
    final database = await openAppDatabase();
    setState(() => _status = 'Preparing reminders');
    final notifications = NotificationService();
    await notifications.init();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        notificationProvider.overrideWithValue(notifications),
      ],
    );
    await container.read(localeCodeProvider.notifier).load();
    await container.read(lockedProvider.notifier).load();
    final elapsed = DateTime.now().difference(started);
    if (elapsed < const Duration(milliseconds: 2800)) {
      await Future<void>.delayed(const Duration(milliseconds: 2800) - elapsed);
    }
    if (!mounted) return;
    setState(() => _container = container);
  }

  @override
  Widget build(BuildContext context) {
    final container = _container;
    if (container == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SplashScreen(status: _status),
      );
    }
    return UncontrolledProviderScope(
      container: container,
      child: const PatientCareApp(),
    );
  }
}
