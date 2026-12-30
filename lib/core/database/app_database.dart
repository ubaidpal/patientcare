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
