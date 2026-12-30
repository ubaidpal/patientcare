import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/file_out.dart';
import '../../state/providers.dart';

Future<void> openStoredDocument(
  BuildContext context,
  WidgetRef ref, {
  required int documentId,
  required String filePath,
  required String fileName,
  required String mimeType,
}) async {
  final s = ref.read(stringsProvider);
  final bytes = await ref.read(documentStoreProvider).read(documentId, filePath);
  if (bytes == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('documentOpenFailed'))));
    }
    return;
  }
  if (!context.mounted) return;
  if (mimeType.startsWith('image/')) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(fileName),
        content: SizedBox(
          width: 320,
          child: Image.memory(Uint8List.fromList(bytes), fit: BoxFit.contain),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('cancel'))),
          FilledButton(
            onPressed: () async {
              await shareBytes(fileName: fileName, bytes: bytes, mimeType: mimeType);
            },
            child: Text(s.t('shareDocument')),
          ),
        ],
      ),
    );
    return;
  }
  await shareBytes(fileName: fileName, bytes: bytes, mimeType: mimeType);
}
