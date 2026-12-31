import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DocumentStore {
  DocumentStore(this.db);

  final Database db;

  Future<Directory> _dir() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'patientcare_docs'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> save({
    required int documentId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final dir = await _dir();
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = p.join(dir.path, '${documentId}_$safe');
    await File(path).writeAsBytes(bytes, flush: true);
    await db.insert(
      'document_blobs',
      {'document_id': documentId, 'bytes': bytes},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return path;
  }

  Future<Uint8List?> read(int documentId, String path) async {
    if (path.isNotEmpty && !path.startsWith('blob:')) {
      final file = File(path);
      if (await file.exists()) {
        return file.readAsBytes();
      }
    }
    final rows = await db.query('document_blobs', where: 'document_id = ?', whereArgs: [documentId]);
    if (rows.isEmpty) return null;
    final data = rows.first['bytes'];
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    return null;
  }

  Future<void> rehydrateAll() async {
    final rows = await db.query('medical_documents');
    for (final row in rows) {
      final id = row['id'] as int;
      final bytes = await read(id, '');
      if (bytes == null) continue;
      final path = await save(
        documentId: id,
        fileName: '${row['file_name'] ?? 'document'}',
        bytes: bytes,
      );
      await db.update('medical_documents', {'file_path': path}, where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> delete(int documentId, String path) async {
    if (path.isNotEmpty && !path.startsWith('blob:')) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await db.delete('document_blobs', where: 'document_id = ?', whereArgs: [documentId]);
  }
}
