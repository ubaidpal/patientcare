import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

class DocumentStore {
  DocumentStore(this.db);

  final Database db;

  Future<String> save({
    required int documentId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    await db.insert(
      'document_blobs',
      {'document_id': documentId, 'bytes': bytes},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return 'blob:$documentId';
  }

  Future<Uint8List?> read(int documentId, String path) async {
    final rows = await db.query('document_blobs', where: 'document_id = ?', whereArgs: [documentId]);
    if (rows.isEmpty) return null;
    final data = rows.first['bytes'];
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    return null;
  }

  Future<void> rehydrateAll() async {}

  Future<void> delete(int documentId, String path) async {
    await db.delete('document_blobs', where: 'document_id = ?', whereArgs: [documentId]);
  }
}
