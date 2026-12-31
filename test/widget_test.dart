import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patientcare/app.dart';
import 'package:patientcare/core/database/app_database.dart';
import 'package:patientcare/data/health_repository.dart';
import 'package:patientcare/data/models.dart';
import 'package:patientcare/features/health/health_screen.dart';
import 'package:patientcare/features/splash/splash_screen.dart';
import 'package:patientcare/shared/save_feedback.dart';
import 'package:patientcare/state/providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('home screen shows PatientCare and empty family prompt', (tester) async {
    final db = await tester.runAsync(
      () => openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi),
    );
    addTearDown(() async => db!.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db!)],
        child: const PatientCareApp(),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PatientCare'), findsWidgets);
    expect(find.text('Add a family member to start a health record.'), findsOneWidget);

    await tester.tap(find.text('Family'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(find.text('Add family member'), findsWidgets);
  });

  testWidgets('splash shows version 1.2 credits and current-year copyright', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen(status: 'Opening local records')));
    await tester.pump();
    expect(find.text('PatientCare'), findsOneWidget);
    expect(find.text('Version 1.2.0'), findsOneWidget);
    expect(find.text('App made by Ubaid Ullah kareem Pal'), findsOneWidget);
    expect(find.text('Contact: ubaidullahpal@gmail.com'), findsOneWidget);
    expect(find.text('All copy Right Reserved © ${DateTime.now().year}'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('save overlay shows saving then saved', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                SaveFeedback.run(context, () async {
                  await Future<void>.delayed(const Duration(milliseconds: 40));
                });
              },
              child: const Text('Save now'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Save now'));
    await tester.pump();
    expect(find.text('Saving data'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
  });

  testWidgets('health screen shows blood pressure 120/80 and range alerts', (tester) async {
    final db = await tester.runAsync(
      () => openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi),
    );
    addTearDown(() async => db!.close());
    await tester.runAsync(() async {
      final repo = HealthRepository(db!);
      final now = DateTime.now().toUtc().toIso8601String();
      final memberId = await repo.saveMember(FamilyMember(fullName: 'Amina', createdAt: now, updatedAt: now));
      final types = await repo.metricTypes();
      final bp = types.firstWhere((item) => item.name == 'Blood pressure');
      final glucose = types.firstWhere((item) => item.name == 'Blood glucose');
      await repo.insert('health_metrics', {
        'member_id': memberId,
        'metric_type_id': bp.id,
        'value': 120,
        'value_secondary': 80,
        'text_value': '120/80',
        'recorded_at': now,
        'notes': '',
        'created_at': now,
      });
      await repo.insert('health_metrics', {
        'member_id': memberId,
        'metric_type_id': glucose.id,
        'value': 220,
        'text_value': '220',
        'recorded_at': now,
        'notes': '',
        'created_at': now,
      });
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db!)],
        child: const MaterialApp(home: HealthScreen()),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      if (find.textContaining('120/80').evaluate().isNotEmpty) break;
    }
    expect(find.textContaining('120/80'), findsWidgets);
    expect(find.textContaining('Normal blood pressure'), findsWidgets);
    expect(find.textContaining('High blood pressure'), findsNothing);
    expect(find.textContaining('High glucose'), findsWidgets);
  });
}
