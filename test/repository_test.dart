import 'package:flutter_test/flutter_test.dart';
import 'package:patientcare/core/database/app_database.dart';
import 'package:patientcare/data/health_repository.dart';
import 'package:patientcare/data/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late HealthRepository repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    repo = HealthRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds generic metric types and lab tests', () async {
    expect(await repo.metricTypes(), isNotEmpty);
    expect(await repo.labTests(), isNotEmpty);
    expect((await repo.metricTypes()).any((item) => item.name == 'Blood pressure'), isTrue);
  });

  test('saves a family member and related medical history', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(
      FamilyMember(
        fullName: 'Amina Khan',
        relationship: 'Mother',
        bloodType: 'B+',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.insert('medical_conditions', {
      'member_id': id,
      'name': 'Seasonal allergy',
      'status': 'active',
      'diagnosed_on': '2024-03-01',
      'notes': '',
      'created_at': now,
      'updated_at': now,
    });
    await repo.insert('allergies', {
      'member_id': id,
      'allergen': 'Penicillin',
      'reaction': 'Rash',
      'severity': 'high',
      'notes': '',
      'created_at': now,
      'updated_at': now,
    });
    final dashboard = await repo.dashboard(id);
    expect(dashboard, isNotNull);
    expect(dashboard!.member.fullName, 'Amina Khan');
    expect(dashboard.activeConditions, hasLength(1));
    expect(dashboard.allergies, hasLength(1));
  });

  test('stores reminders, adherence, and period summaries', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(
      FamilyMember(fullName: 'Noor', createdAt: now, updatedAt: now),
    );
    final medId = await repo.insert('medications', {
      'member_id': id,
      'name': 'Recorded tablet',
      'dosage': '1',
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
    await repo.logDose(memberId: id, medicationId: medId, status: 'taken');
    await repo.logDose(memberId: id, medicationId: medId, status: 'missed');
    await repo.saveReminder({
      'member_id': id,
      'related_type': 'custom',
      'title': 'Follow-up call',
      'body': '',
      'remind_at': now,
      'repeat_rule': 'none',
      'enabled': 1,
    });
    final summary = await repo.summary(
      id,
      from: DateTime.now().subtract(const Duration(days: 1)),
      to: DateTime.now().add(const Duration(days: 1)),
    );
    expect(summary.dosesTaken, 1);
    expect(summary.dosesMissed, 1);
    expect(summary.adherenceLabel, '50%');
    expect(await repo.reminders(memberId: id), hasLength(1));
  });

  test('lab results can keep an attached document id', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(
      FamilyMember(fullName: 'Hina', createdAt: now, updatedAt: now),
    );
    final tests = await repo.labTests();
    await repo.insert('lab_results', {
      'member_id': id,
      'lab_test_id': tests.first.id,
      'value': '13.2',
      'unit': 'g/dL',
      'tested_at': now,
      'document_id': null,
      'created_at': now,
    });
    final history = await repo.labHistory(id, testId: tests.first.id);
    expect(history, hasLength(1));
    expect(history.first['value'], '13.2');
  });

  test('stores blood pressure as systolic and diastolic values', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(
      FamilyMember(fullName: 'Sana', createdAt: now, updatedAt: now),
    );
    final types = await repo.metricTypes();
    final bp = types.firstWhere((item) => item.name == 'Blood pressure');
    await repo.insert('health_metrics', {
      'member_id': id,
      'metric_type_id': bp.id,
      'value': 120,
      'value_secondary': 80,
      'text_value': '120/80',
      'recorded_at': now,
      'notes': '',
      'created_at': now,
    });
    final metrics = await repo.metrics(id, typeId: bp.id);
    expect(metrics, hasLength(1));
    expect(metrics.first.displayValue, '120/80 mmHg');
    expect(bp.valueKind, 'pair');
    expect(bp.referenceLow, 90);
    expect(bp.referenceHigh, 139);
    expect(bp.secondaryLow, 60);
    expect(bp.secondaryHigh, 89);
    await repo.update('health_metrics', metrics.first.id!, {
      'value': 118,
      'value_secondary': 76,
      'text_value': '118/76',
    });
    final updated = await repo.metrics(id, typeId: bp.id);
    expect(updated.first.displayValue, '118/76 mmHg');
  });

  test('deleting a member cascades related records', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(
      FamilyMember(fullName: 'Omar', createdAt: now, updatedAt: now),
    );
    await repo.insert('medical_notes', {
      'member_id': id,
      'title': 'Visit note',
      'body': 'Follow-up recorded',
      'note_date': now,
      'created_at': now,
      'updated_at': now,
    });
    await repo.deleteMember(id);
    expect(await repo.listForMember('medical_notes', id), isEmpty);
    expect(await repo.members(), isEmpty);
  });
}
