import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patientcare/app.dart';
import 'package:patientcare/core/database/app_database.dart';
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
}
