import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

class AudioStore {
  AudioStore(this.db);

  final Database db;

  Future<String> save({
    required int audioId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    await db.insert(
      'audio_blobs',
      {'audio_id': audioId, 'bytes': bytes},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return 'blob:$audioId';
  }

  Future<Uint8List?> read(int audioId, String path) async {
    final rows = await db.query('audio_blobs', where: 'audio_id = ?', whereArgs: [audioId]);
    if (rows.isEmpty) return null;
    final data = rows.first['bytes'];
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    return null;
  }

  Future<void> delete(int audioId, String path) async {
    await db.delete('audio_blobs', where: 'audio_id = ?', whereArgs: [audioId]);
  }

  Future<void> rehydrateAll() async {}
}
