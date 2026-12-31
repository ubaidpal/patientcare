import 'dart:convert';
import 'dart:typed_data';

import '../storage/audio_store.dart';
import '../storage/document_store.dart';
import '../../data/health_repository.dart';
import 'backup_crypto.dart';

class BackupService {
  BackupService(this.repository, {this.documents, this.audio});

  final HealthRepository repository;
  final DocumentStore? documents;
  final AudioStore? audio;

  Future<String> createEncryptedBackup(String password) async {
    final dump = await repository.dumpAll();
    final serializable = <String, dynamic>{};
    dump.forEach((table, rows) {
      serializable[table] = rows.map((row) {
        final copy = <String, dynamic>{};
        row.forEach((key, value) {
          if (value is Uint8List) {
            copy[key] = {'__blob__': base64Encode(value)};
          } else if (value is List<int>) {
            copy[key] = {'__blob__': base64Encode(value)};
          } else {
            copy[key] = value;
          }
        });
        return copy;
      }).toList();
    });
    final json = jsonEncode({
      'app': 'PatientCare',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': serializable,
    });
    return BackupCrypto.encryptJson(json, password);
  }

  Future<void> restoreEncryptedBackup(String payload, String password) async {
    final json = await BackupCrypto.decryptJson(payload, password);
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;
    final dump = <String, List<Map<String, Object?>>>{};
    tables.forEach((table, rows) {
      dump[table] = (rows as List).map((row) {
        final map = Map<String, Object?>.from(row as Map);
        map.updateAll((key, value) {
          if (value is Map && value['__blob__'] is String) {
            return Uint8List.fromList(base64Decode(value['__blob__'] as String));
          }
          return value;
        });
        return map;
      }).toList();
    });
    await repository.restoreDump(dump);
    await documents?.rehydrateAll();
    await audio?.rehydrateAll();
  }
}
