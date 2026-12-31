import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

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
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DocumentViewerScreen(
        fileName: fileName,
        mimeType: mimeType,
        bytes: Uint8List.fromList(bytes),
      ),
    ),
  );
}

class DocumentViewerScreen extends ConsumerWidget {
  const DocumentViewerScreen({
    super.key,
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isImage = mimeType.startsWith('image/') || _looksLikeImage(fileName);
    final isPdf = mimeType == 'application/pdf' || fileName.toLowerCase().endsWith('.pdf');
    return Scaffold(
      appBar: AppBar(
        title: Text(fileName),
        actions: [
          IconButton(
            tooltip: s.t('shareDocument'),
            onPressed: () => shareBytes(fileName: fileName, bytes: bytes, mimeType: mimeType),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: isImage
          ? InteractiveViewer(
              minScale: 0.6,
              maxScale: 5,
              child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
            )
          : isPdf
              ? PdfPreview(
                  build: (_) async => bytes,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                  allowPrinting: true,
                  allowSharing: true,
                  pdfFileName: fileName,
                )
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.t('documentPreviewLimited'), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => shareBytes(fileName: fileName, bytes: bytes, mimeType: mimeType),
                          child: Text(s.t('shareDocument')),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  bool _looksLikeImage(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith('.png') || lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.webp');
  }
}
