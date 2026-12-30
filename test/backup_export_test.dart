import 'package:flutter_test/flutter_test.dart';
import 'package:patientcare/core/backup/backup_crypto.dart';
import 'package:patientcare/core/backup/backup_service.dart';
import 'package:patientcare/core/database/app_database.dart';
import 'package:patientcare/core/export/exporters.dart';
import 'package:patientcare/core/security/pin_hasher.dart';
import 'package:patientcare/data/health_repository.dart';
import 'package:patientcare/data/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('PIN hash verifies and rejects wrong values', () async {
    final stored = await PinHasher.hash('2468');
    expect(await PinHasher.verify('2468', stored), isTrue);
    expect(await PinHasher.verify('0000', stored), isFalse);
  });

  test('encrypted backup round-trips JSON', () async {
    const payload = '{"hello":"world"}';
    final encrypted = await BackupCrypto.encryptJson(payload, 'safe-password');
    expect(encrypted.startsWith('PCBK1.'), isTrue);
    expect(await BackupCrypto.decryptJson(encrypted, 'safe-password'), payload);
  });

  test('backup restore recreates family records', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(db.close);
    final repo = HealthRepository(db);
    final now = DateTime.now().toUtc().toIso8601String();
    await repo.saveMember(FamilyMember(fullName: 'Sara', createdAt: now, updatedAt: now));
    final backup = BackupService(repo);
    final payload = await backup.createEncryptedBackup('family-secret');
    await repo.deleteMember((await repo.members()).first.id!);
    expect(await repo.members(), isEmpty);
    await backup.restoreEncryptedBackup(payload, 'family-secret');
    expect((await repo.members()).single.fullName, 'Sara');
  });

  test('CSV and PDF exports include the member name or measurements', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(db.close);
    final repo = HealthRepository(db);
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await repo.saveMember(FamilyMember(fullName: 'Hassan', createdAt: now, updatedAt: now));
    final types = await repo.metricTypes();
    await repo.insert('health_metrics', {
      'member_id': id,
      'metric_type_id': types.first.id,
      'value': 70.5,
      'recorded_at': now,
      'created_at': now,
    });
    final exporter = ReportExporter(repo);
    final csv = await exporter.memberCsv(id);
    expect(csv, contains('measurement'));
    expect(csv, contains('70.5'));
    final pdf = await exporter.memberPdf(id);
    expect(pdf.length, greaterThan(100));
  });
}
