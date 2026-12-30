import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/notifications/notification_service.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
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
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const PatientCareApp(),
    ),
  );
}
