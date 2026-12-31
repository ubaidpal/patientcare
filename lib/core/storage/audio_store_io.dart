import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AudioStore {
  AudioStore(this.db);

  final Database db;

  Future<Directory> _dir() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'patientcare_audio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> save({
    required int audioId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final dir = await _dir();
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = p.join(dir.path, '${audioId}_$safe');
    await File(path).writeAsBytes(bytes, flush: true);
    await db.insert(
      'audio_blobs',
      {'audio_id': audioId, 'bytes': bytes},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return path;
  }

  Future<Uint8List?> read(int audioId, String path) async {
    if (path.isNotEmpty && !path.startsWith('blob:')) {
      final file = File(path);
      if (await file.exists()) {
        return file.readAsBytes();
      }
    }
    final rows = await db.query('audio_blobs', where: 'audio_id = ?', whereArgs: [audioId]);
    if (rows.isEmpty) return null;
    return _asBytes(rows.first['bytes']);
  }

  Future<void> delete(int audioId, String path) async {
    if (path.isNotEmpty && !path.startsWith('blob:')) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await db.delete('audio_blobs', where: 'audio_id = ?', whereArgs: [audioId]);
  }

  Future<void> rehydrateAll() async {
    final rows = await db.query('doctor_audio');
    for (final row in rows) {
      final id = row['id'] as int;
      final bytes = await read(id, '');
      if (bytes == null) continue;
      final path = await save(
        audioId: id,
        fileName: '${row['file_name'] ?? 'recording.mp3'}',
        bytes: bytes,
      );
      await db.update('doctor_audio', {'file_path': path}, where: 'id = ?', whereArgs: [id]);
    }
  }
}

Uint8List? _asBytes(Object? data) {
  if (data is Uint8List) return data;
  if (data is List<int>) return Uint8List.fromList(data);
  return null;
}
