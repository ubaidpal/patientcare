import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<Uint8List?> readPickedFile(PlatformFile file) async {
  if (file.bytes != null && file.bytes!.isNotEmpty) {
    return file.bytes;
  }
  if (file.readStream != null) {
    final chunks = <int>[];
    await for (final chunk in file.readStream!) {
      chunks.addAll(chunk);
    }
    if (chunks.isNotEmpty) return Uint8List.fromList(chunks);
  }
  return null;
}
