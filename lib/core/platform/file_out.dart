import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> shareBytes({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final file = XFile.fromData(bytes, mimeType: mimeType, name: fileName);
  await SharePlus.instance.share(
    ShareParams(
      files: [file],
      fileNameOverrides: [fileName],
      downloadFallbackEnabled: true,
    ),
  );
}

Future<void> shareTextFile({
  required String fileName,
  required String contents,
  required String mimeType,
}) {
  return shareBytes(
    fileName: fileName,
    bytes: Uint8List.fromList(utf8.encode(contents)),
    mimeType: mimeType,
  );
}
