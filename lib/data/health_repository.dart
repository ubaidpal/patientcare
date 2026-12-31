import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../core/database/schema.dart';
import 'models.dart';

class HealthRepository {
  HealthRepository(this.db);

  final Database db;

  String get _now => DateTime.now().toUtc().toIso8601String();

  Future<String?> setting(String key) async {
    final rows = await db.query('app_settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FamilyMember>> members() async {
    final rows = await db.query('family_members', orderBy: 'is_primary DESC, full_name ASC');
    return rows.map(FamilyMember.fromMap).toList();
  }

  Future<FamilyMember?> member(int id) async {
    final rows = await db.query('family_members', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  Future<int> saveMember(FamilyMember member) async {
    final now = _now;
    final map = member.toMap()
      ..['updated_at'] = now
      ..putIfAbsent('created_at', () => now);
    if (member.isPrimary) {
      await db.update('family_members', {'is_primary': 0});
    }
    if (member.id == null) {
      map.remove('id');
      map['created_at'] = now;
      return db.insert('family_members', map);
    }
    await db.update('family_members', map, where: 'id = ?', whereArgs: [member.id]);
    return member.id!;
  }

  Future<void> deleteMember(int id) async {
    await db.delete('family_members', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Doctor>> doctors() async {
    final rows = await db.query('doctors', orderBy: 'name ASC');
    return rows.map(Doctor.fromMap).toList();
  }

  Future<int> saveDoctor(Doctor doctor) async {
    final now = _now;
    if (doctor.id == null) {
      return db.insert('doctors', doctor.toMap(now));
    }
    await db.update('doctors', doctor.toMap(now), where: 'id = ?', whereArgs: [doctor.id]);
    return doctor.id!;
  }

  Future<void> deleteDoctor(int id) async {
    await db.delete('doctors', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> listForMember(String table, int memberId, {String orderBy = 'id DESC'}) {
    return db.query(table, where: 'member_id = ?', whereArgs: [memberId], orderBy: orderBy);
  }

  Future<int> insert(String table, Map<String, Object?> values) => db.insert(table, values);

  Future<void> update(String table, int id, Map<String, Object?> values) {
    return db.update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String table, int id) {
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MetricType>> metricTypes() async {
    final rows = await db.query('metric_types', orderBy: "CASE name WHEN 'Blood pressure' THEN 0 WHEN 'Blood glucose' THEN 1 ELSE 2 END, name ASC");
    return rows.map(MetricType.fromMap).toList();
  }

  Future<int> addMetricType({required String name, required String unit, String category = 'custom'}) {
    return db.insert('metric_types', {
      'name': name,
      'unit': unit,
      'category': category,
      'value_kind': 'number',
      'is_system': 0,
      'created_at': _now,
    });
  }

  Future<List<LabTest>> labTests() async {
    final rows = await db.query('lab_tests', orderBy: 'is_system DESC, name ASC');
    return rows.map(LabTest.fromMap).toList();
  }

  Future<int> addLabTest({
    required String name,
    String category = 'custom',
    String unit = '',
    double? low,
    double? high,
  }) {
    return db.insert('lab_tests', {
      'name': name,
      'category': category,
      'default_unit': unit,
      'reference_low': low,
      'reference_high': high,
      'is_system': 0,
      'created_at': _now,
    });
  }

  Future<List<HealthMetric>> metrics(int memberId, {int? typeId}) async {
    final where = typeId == null ? 'm.member_id = ?' : 'm.member_id = ? AND m.metric_type_id = ?';
    final args = typeId == null ? [memberId] : [memberId, typeId];
    final rows = await db.rawQuery('''
SELECT m.*, t.name AS metric_name, t.unit AS unit
FROM health_metrics m
JOIN metric_types t ON t.id = m.metric_type_id
WHERE $where
ORDER BY m.recorded_at ASC
''', args);
    return rows
        .map(
          (row) => HealthMetric(
            id: row['id'] as int?,
            memberId: row['member_id'] as int,
            metricTypeId: row['metric_type_id'] as int,
            metricName: row['metric_name'] as String? ?? '',
            unit: row['unit'] as String? ?? '',
            value: (row['value'] as num?)?.toDouble(),
            valueSecondary: (row['value_secondary'] as num?)?.toDouble(),
            textValue: row['text_value'] as String? ?? '',
            recordedAt: row['recorded_at'] as String? ?? '',
            notes: row['notes'] as String? ?? '',
          ),
        )
        .toList();
  }

  Future<List<NamedRecord>> namedRows({
    required String sql,
    required List<Object?> args,
    required String titleKey,
    String subtitleKey = '',
    String detailKey = '',
    String whenKey = '',
  }) async {
    final rows = await db.rawQuery(sql, args);
    return rows
        .map(
          (row) => NamedRecord(
            id: row['id'] as int?,
            memberId: row['member_id'] as int? ?? 0,
            title: '${row[titleKey] ?? ''}',
            subtitle: subtitleKey.isEmpty ? '' : '${row[subtitleKey] ?? ''}',
            detail: detailKey.isEmpty ? '' : '${row[detailKey] ?? ''}',
            when: whenKey.isEmpty ? null : row[whenKey] as String?,
            extra: row,
          ),
        )
        .toList();
  }

  Future<DashboardData?> dashboard(int memberId) async {
    final person = await member(memberId);
    if (person == null) return null;
    return DashboardData(
      member: person,
      activeConditions: await namedRows(
        sql: "SELECT * FROM medical_conditions WHERE member_id = ? AND status != 'resolved' ORDER BY diagnosed_on DESC",
        args: [memberId],
        titleKey: 'name',
        subtitleKey: 'status',
        detailKey: 'notes',
        whenKey: 'diagnosed_on',
      ),
      allergies: await namedRows(
        sql: 'SELECT * FROM allergies WHERE member_id = ? ORDER BY allergen',
        args: [memberId],
        titleKey: 'allergen',
        subtitleKey: 'severity',
        detailKey: 'reaction',
      ),
      activeMedications: await namedRows(
        sql: 'SELECT * FROM medications WHERE member_id = ? AND is_active = 1 ORDER BY name',
        args: [memberId],
        titleKey: 'name',
        subtitleKey: 'dosage',
        detailKey: 'instructions',
      ),
      todayDoses: [
        for (final row in await todayScheduleForMember(memberId))
          NamedRecord(
            id: row['id'] as int?,
            memberId: memberId,
            title: '${row['med_name'] ?? ''}',
            subtitle: '${row['time_of_day'] ?? ''} · ${row['dose_amount'] ?? row['dosage'] ?? ''}',
            when: '${row['time_of_day'] ?? ''}',
            extra: row,
          ),
      ],
      upcomingAppointments: await namedRows(
        sql: '''
SELECT * FROM appointments
WHERE member_id = ? AND scheduled_at >= ? AND status = 'scheduled'
ORDER BY scheduled_at ASC LIMIT 5
''',
        args: [memberId, DateTime.now().toUtc().toIso8601String()],
        titleKey: 'title',
        subtitleKey: 'location',
        whenKey: 'scheduled_at',
      ),
      recentMetrics: (await metrics(memberId)).reversed.take(5).toList(),
      recentLabs: await namedRows(
        sql: '''
SELECT r.*, t.name AS test_name
FROM lab_results r
JOIN lab_tests t ON t.id = r.lab_test_id
WHERE r.member_id = ?
ORDER BY r.tested_at DESC LIMIT 5
''',
        args: [memberId],
        titleKey: 'test_name',
        subtitleKey: 'value',
        detailKey: 'unit',
        whenKey: 'tested_at',
      ),
    );
  }

  Future<List<Map<String, Object?>>> todaySchedule() async {
    final today = DateTime.now();
    return db.rawQuery('''
SELECT s.*, m.name AS med_name, m.member_id, m.dosage, f.full_name
FROM medication_schedules s
JOIN medications m ON m.id = s.medication_id
JOIN family_members f ON f.id = m.member_id
WHERE m.is_active = 1
ORDER BY s.time_of_day
''').then((rows) => rows.where((row) {
          final days = '${row['days_of_week'] ?? ''}';
          return days.split(',').contains('${today.weekday}');
        }).toList());
  }

  Future<void> logDose({
    required int memberId,
    required int medicationId,
    int? scheduleId,
    required String status,
    String notes = '',
  }) async {
    await db.insert('medication_logs', {
      'schedule_id': scheduleId,
      'medication_id': medicationId,
      'member_id': memberId,
      'scheduled_at': _now,
      'taken_at': status == 'taken' ? _now : null,
      'status': status,
      'notes': notes,
      'created_at': _now,
    });
  }

  Future<List<Map<String, Object?>>> upcomingAppointments() {
    return db.rawQuery('''
SELECT a.*, f.full_name, d.name AS doctor_name
FROM appointments a
JOIN family_members f ON f.id = a.member_id
LEFT JOIN doctors d ON d.id = a.doctor_id
WHERE a.scheduled_at >= ?
ORDER BY a.scheduled_at ASC
''', [DateTime.now().subtract(const Duration(hours: 1)).toUtc().toIso8601String()]);
  }

  Future<Map<String, List<Map<String, Object?>>>> dumpAll() async {
    final dump = <String, List<Map<String, Object?>>>{};
    for (final table in backupTables) {
      dump[table] = await db.query(table);
    }
    return dump;
  }

  Future<void> restoreDump(Map<String, List<Map<String, Object?>>> dump) async {
    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      for (final table in backupTables.reversed) {
        await txn.delete(table);
      }
      for (final table in backupTables) {
        final rows = dump[table] ?? const [];
        for (final row in rows) {
          final values = Map<String, Object?>.from(row);
          if (values['bytes'] is List && values['bytes'] is! Uint8List) {
            values['bytes'] = Uint8List.fromList(List<int>.from(values['bytes'] as List));
          }
          await txn.insert(table, values);
        }
      }
      await txn.execute('PRAGMA foreign_keys = ON');
    });
  }

  Future<int> count(String table) async {
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return (result.first['c'] as int?) ?? 0;
  }

  Future<Map<String, Object?>?> byId(String table, int id) async {
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<List<Map<String, Object?>>> todayScheduleForMember(int memberId) async {
    final today = DateTime.now();
    final rows = await db.rawQuery('''
SELECT s.*, m.name AS med_name, m.member_id, m.dosage, m.instructions, f.full_name
FROM medication_schedules s
JOIN medications m ON m.id = s.medication_id
JOIN family_members f ON f.id = m.member_id
WHERE m.is_active = 1 AND m.member_id = ?
ORDER BY s.time_of_day
''', [memberId]);
    return rows.where((row) {
      final days = '${row['days_of_week'] ?? ''}';
      return days.split(',').map((part) => part.trim()).contains('${today.weekday}');
    }).toList();
  }

  Future<Map<int, String>> todayDoseStatus(int memberId) async {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).toUtc().toIso8601String();
    final end = DateTime(today.year, today.month, today.day, 23, 59, 59).toUtc().toIso8601String();
    final rows = await db.query(
      'medication_logs',
      where: 'member_id = ? AND scheduled_at BETWEEN ? AND ?',
      whereArgs: [memberId, start, end],
      orderBy: 'id ASC',
    );
    final status = <int, String>{};
    for (final row in rows) {
      final scheduleId = row['schedule_id'] as int?;
      if (scheduleId != null) {
        status[scheduleId] = '${row['status'] ?? ''}';
      }
    }
    return status;
  }

  Future<List<Map<String, Object?>>> adherenceLogs(int memberId, {int limit = 50}) {
    return db.rawQuery('''
SELECT l.*, m.name AS med_name
FROM medication_logs l
JOIN medications m ON m.id = l.medication_id
WHERE l.member_id = ?
ORDER BY l.scheduled_at DESC
LIMIT ?
''', [memberId, limit]);
  }

  Future<List<Map<String, Object?>>> reminders({int? memberId}) {
    if (memberId == null) {
      return db.query('reminders', orderBy: 'remind_at ASC');
    }
    return db.query(
      'reminders',
      where: 'member_id = ? OR member_id IS NULL',
      whereArgs: [memberId],
      orderBy: 'remind_at ASC',
    );
  }

  Future<int> saveReminder(Map<String, Object?> values) async {
    final id = values['id'] as int?;
    final payload = Map<String, Object?>.from(values)..remove('id');
    if (id == null) {
      payload['created_at'] = _now;
      return db.insert('reminders', payload);
    }
    await db.update('reminders', payload, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<List<Map<String, Object?>>> labHistory(int memberId, {int? testId}) {
    if (testId == null) {
      return db.rawQuery('''
SELECT r.*, t.name AS test_name, t.default_unit, t.reference_low AS catalog_low, t.reference_high AS catalog_high
FROM lab_results r
JOIN lab_tests t ON t.id = r.lab_test_id
WHERE r.member_id = ?
ORDER BY r.tested_at ASC
''', [memberId]);
    }
    return db.rawQuery('''
SELECT r.*, t.name AS test_name, t.default_unit, t.reference_low AS catalog_low, t.reference_high AS catalog_high
FROM lab_results r
JOIN lab_tests t ON t.id = r.lab_test_id
WHERE r.member_id = ? AND r.lab_test_id = ?
ORDER BY r.tested_at ASC
''', [memberId, testId]);
  }

  Future<MemberSummary> summary(int memberId, {required DateTime from, required DateTime to}) async {
    final start = from.toUtc().toIso8601String();
    final end = to.toUtc().toIso8601String();
    Future<int> countWhere(String sql, List<Object?> args) async {
      final result = await db.rawQuery(sql, args);
      return (result.first['c'] as int?) ?? 0;
    }

    final taken = await countWhere(
      "SELECT COUNT(*) AS c FROM medication_logs WHERE member_id = ? AND scheduled_at BETWEEN ? AND ? AND status = 'taken'",
      [memberId, start, end],
    );
    final missed = await countWhere(
      "SELECT COUNT(*) AS c FROM medication_logs WHERE member_id = ? AND scheduled_at BETWEEN ? AND ? AND status = 'missed'",
      [memberId, start, end],
    );
    final skipped = await countWhere(
      "SELECT COUNT(*) AS c FROM medication_logs WHERE member_id = ? AND scheduled_at BETWEEN ? AND ? AND status = 'skipped'",
      [memberId, start, end],
    );
    return MemberSummary(
      measurements: await countWhere(
        'SELECT COUNT(*) AS c FROM health_metrics WHERE member_id = ? AND recorded_at BETWEEN ? AND ?',
        [memberId, start, end],
      ),
      labs: await countWhere(
        'SELECT COUNT(*) AS c FROM lab_results WHERE member_id = ? AND tested_at BETWEEN ? AND ?',
        [memberId, start, end],
      ),
      appointments: await countWhere(
        'SELECT COUNT(*) AS c FROM appointments WHERE member_id = ? AND scheduled_at BETWEEN ? AND ?',
        [memberId, start, end],
      ),
      dosesTaken: taken,
      dosesMissed: missed,
      dosesSkipped: skipped,
    );
  }
}
