import 'package:sqflite/sqflite.dart';

import 'database_loader.dart';
import 'schema.dart';

Future<Database> openAppDatabase({
  String? path,
  DatabaseFactory? factory,
}) async {
  await configureDatabaseFactory();
  final dbFactory = factory ?? databaseFactory;
  final dbPath = path ?? await resolveDatabasePath();
  return dbFactory.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await applySchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await migrateSchema(db, oldVersion, newVersion);
      },
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );
}

Future<void> applySchema(Database db) async {
  for (final statement in createStatements) {
    await db.execute(statement);
  }
  for (final statement in indexStatements) {
    await db.execute(statement);
  }
  await seedCatalogs(db);
}

Future<void> migrateSchema(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 1) {
    await applySchema(db);
    return;
  }
  if (oldVersion < 2) {
    await db.execute('ALTER TABLE lab_results ADD COLUMN document_id INTEGER');
  }
  if (oldVersion < 3) {
    await db.execute('ALTER TABLE metric_types ADD COLUMN reference_low REAL');
    await db.execute('ALTER TABLE metric_types ADD COLUMN reference_high REAL');
    await db.execute('ALTER TABLE metric_types ADD COLUMN secondary_low REAL');
    await db.execute('ALTER TABLE metric_types ADD COLUMN secondary_high REAL');
    for (final item in seedMetricTypes) {
      await db.update(
        'metric_types',
        {
          'reference_low': item['reference_low'],
          'reference_high': item['reference_high'],
          'secondary_low': item['secondary_low'],
          'secondary_high': item['secondary_high'],
        },
        where: 'name = ?',
        whereArgs: [item['name']],
      );
    }
  }
  if (oldVersion < 4) {
    for (final item in seedMetricTypes) {
      await db.update(
        'metric_types',
        {
          'reference_low': item['reference_low'],
          'reference_high': item['reference_high'],
          'secondary_low': item['secondary_low'],
          'secondary_high': item['secondary_high'],
        },
        where: 'name = ?',
        whereArgs: [item['name']],
      );
    }
  }
  if (oldVersion < 5) {
    await db.execute('''
CREATE TABLE doctor_audio (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  doctor_id INTEGER,
  title TEXT NOT NULL,
  recorded_at TEXT NOT NULL,
  duration_seconds INTEGER NOT NULL DEFAULT 0,
  file_name TEXT NOT NULL,
  file_path TEXT NOT NULL DEFAULT '',
  mime_type TEXT NOT NULL DEFAULT 'audio/mpeg',
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''');
    await db.execute('''
CREATE TABLE audio_blobs (
  audio_id INTEGER PRIMARY KEY,
  bytes BLOB NOT NULL,
  FOREIGN KEY (audio_id) REFERENCES doctor_audio(id) ON DELETE CASCADE
)
''');
    await db.execute('CREATE INDEX idx_audio_member ON doctor_audio(member_id, recorded_at)');
  }
}

Future<void> seedCatalogs(Database db) async {
  final now = DateTime.now().toUtc().toIso8601String();
  for (final item in seedMetricTypes) {
    await db.insert('metric_types', {
      ...item,
      'is_system': 1,
      'created_at': now,
    });
  }
  for (final item in seedLabTests) {
    await db.insert('lab_tests', {
      ...item,
      'is_system': 1,
      'created_at': now,
    });
  }
}
