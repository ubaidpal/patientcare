import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';

import 'package:patientcare/core/backup/backup_crypto.dart';
import 'package:patientcare/core/backup/backup_service.dart';
import 'package:patientcare/core/database/app_database.dart';
import 'package:patientcare/core/dates.dart';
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

  test('backup restore keeps uploaded report bytes and doctor audio', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(db.close);
    final repo = HealthRepository(db);
    final now = DateTime.now().toUtc().toIso8601String();
    final memberId = await repo.saveMember(FamilyMember(fullName: 'Nadia', createdAt: now, updatedAt: now));
    final documentId = await repo.insert('medical_documents', {
      'member_id': memberId,
      'title': 'Lab scan',
      'category': 'lab',
      'file_name': 'scan.pdf',
      'file_path': 'old-phone/scan.pdf',
      'mime_type': 'application/pdf',
      'file_size': 4,
      'document_date': '2026-12-31',
      'notes': '',
      'created_at': now,
    });
    await db.insert('document_blobs', {
      'document_id': documentId,
      'bytes': Uint8List.fromList([1, 2, 3, 4]),
    });
    final audioId = await repo.insert('doctor_audio', {
      'member_id': memberId,
      'title': 'Visit notes',
      'recorded_at': now,
      'duration_seconds': 12,
      'file_name': 'visit.mp3',
      'file_path': 'old-phone/visit.mp3',
      'mime_type': 'audio/mpeg',
      'notes': '',
      'created_at': now,
    });
    await db.insert('audio_blobs', {
      'audio_id': audioId,
      'bytes': Uint8List.fromList([9, 8, 7]),
    });
    final backup = BackupService(repo);
    final payload = await backup.createEncryptedBackup('family-secret');
    await repo.deleteMember(memberId);
    await backup.restoreEncryptedBackup(payload, 'family-secret');
    final docs = await repo.listForMember('medical_documents', (await repo.members()).single.id!);
    expect(docs, hasLength(1));
    final blob = await db.query('document_blobs');
    expect(blob, hasLength(1));
    expect(blob.first['bytes'], isA<List<int>>());
    final audio = await db.query('audio_blobs');
    expect(audio, hasLength(1));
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
    expect(csv, contains(RegExp(r'\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} (AM|PM)')));
  });

  test('export timestamps use year-month-day and AM/PM', () {
    expect(formatExportDateTime('2026-12-31T17:05:09.000'), matches(RegExp(r'^2026-12-31 \d{2}:05:09 (AM|PM)$')));
    expect(formatExportNow(DateTime(2026, 12, 31, 17, 5, 9)), '2026-12-31 05:05:09 PM');
  });
}
