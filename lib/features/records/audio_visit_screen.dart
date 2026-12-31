import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/dates.dart';
import '../../core/platform/file_bytes.dart';
import '../../shared/date_fields.dart';
import '../../shared/save_feedback.dart';
import '../../state/providers.dart';

class AudioVisitScreen extends ConsumerStatefulWidget {
  const AudioVisitScreen({super.key, required this.memberId, this.existing});

  final int memberId;
  final Map<String, Object?>? existing;

  @override
  ConsumerState<AudioVisitScreen> createState() => _AudioVisitScreenState();
}

class _AudioVisitScreenState extends ConsumerState<AudioVisitScreen> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  int? _doctorId;
  DateTime _when = DateTime.now();
  bool _recording = false;
  bool _playing = false;
  int _seconds = 0;
  Timer? _timer;
  String? _tempPath;
  Uint8List? _bytes;
  String _fileName = 'doctor-visit.mp3';
  String _mime = 'audio/mpeg';
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _title.text = '${existing['title'] ?? ''}';
      _notes.text = '${existing['notes'] ?? ''}';
      _doctorId = existing['doctor_id'] as int?;
      _when = parseStoredDate('${existing['recorded_at'] ?? ''}') ?? DateTime.now();
      _fileName = '${existing['file_name'] ?? _fileName}';
      _mime = '${existing['mime_type'] ?? _mime}';
      _seconds = (existing['duration_seconds'] as num?)?.toInt() ?? 0;
      _loadExisting();
    }
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  Future<void> _loadExisting() async {
    final existing = widget.existing;
    if (existing == null) return;
    final bytes = await ref.read(audioStoreProvider).read(existing['id'] as int, '${existing['file_path'] ?? ''}');
    if (!mounted || bytes == null) return;
    setState(() => _bytes = bytes);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _title.dispose();
    _notes.dispose();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    final s = ref.read(stringsProvider);
    if (_recording) {
      final path = await _recorder.stop();
      _timer?.cancel();
      setState(() => _recording = false);
      if (path == null) return;
      final fileBytes = await readLocalPath(path);
      if (fileBytes == null) {
        setState(() => _error = s.t('audioSaveFailed'));
        return;
      }
      setState(() {
        _tempPath = path;
        _bytes = fileBytes;
        _fileName = p.basename(path);
        _mime = _mimeFor(_fileName);
      });
      return;
    }
    if (!await _recorder.hasPermission()) {
      setState(() => _error = s.t('micDenied'));
      return;
    }
    final dir = await getTemporaryDirectory();
    final encoder = await _pickEncoder();
    final ext = encoder == AudioEncoder.wav ? 'wav' : 'm4a';
    final path = p.join(dir.path, 'doctor-visit-${DateTime.now().millisecondsSinceEpoch}.$ext');
    await _recorder.start(RecordConfig(encoder: encoder), path: path);
    _seconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    setState(() {
      _recording = true;
      _error = null;
      _playing = false;
    });
  }

  Future<AudioEncoder> _pickEncoder() async {
    if (await _recorder.isEncoderSupported(AudioEncoder.aacLc)) return AudioEncoder.aacLc;
    if (await _recorder.isEncoderSupported(AudioEncoder.wav)) return AudioEncoder.wav;
    return AudioEncoder.aacLc;
  }

  Future<void> _importMp3() async {
    final picked = await FilePicker.platform.pickFiles(
      withData: true,
      withReadStream: true,
      type: FileType.custom,
      allowedExtensions: const ['mp3', 'm4a', 'wav', 'aac'],
    );
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    final bytes = await readPickedFile(file);
    if (bytes == null) return;
    setState(() {
      _bytes = bytes;
      _fileName = file.name.toLowerCase().endsWith('.mp3') ? file.name : file.name;
      _mime = _mimeFor(file.name);
      if (_title.text.trim().isEmpty) _title.text = file.name;
    });
  }

  Future<void> _togglePlay() async {
    if (_bytes == null) return;
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
      return;
    }
    await _player.play(BytesSource(_bytes!, mimeType: _mime));
    setState(() => _playing = true);
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    if (_title.text.trim().isEmpty) {
      setState(() => _error = s.t('required'));
      return;
    }
    if (_bytes == null) {
      setState(() => _error = s.t('audioRequired'));
      return;
    }
    final saved = await SaveFeedback.run(context, () async {
      final repo = ref.read(repositoryProvider);
      final now = DateTime.now().toUtc().toIso8601String();
      final values = <String, Object?>{
        'member_id': widget.memberId,
        'doctor_id': _doctorId,
        'title': _title.text.trim(),
        'recorded_at': dateTimeIso(_when),
        'duration_seconds': _seconds,
        'file_name': _fileName,
        'file_path': widget.existing?['file_path'] ?? '',
        'mime_type': _mime,
        'notes': _notes.text.trim(),
      };
      final existingId = widget.existing?['id'] as int?;
      final id = existingId ?? await repo.insert('doctor_audio', {...values, 'created_at': now});
      if (existingId != null) {
        await repo.update('doctor_audio', existingId, values);
      }
      final path = await ref.read(audioStoreProvider).save(audioId: id, fileName: _fileName, bytes: _bytes!);
      await repo.update('doctor_audio', id, {'file_path': path});
      refreshData(ref);
      return true;
    });
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? s.t('recordDoctorVisit') : s.t('edit'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.t('audioVisitHint')),
          const SizedBox(height: 12),
          TextField(controller: _title, decoration: InputDecoration(labelText: s.t('audioTitle'))),
          const SizedBox(height: 12),
          FutureBuilder(
            future: ref.read(repositoryProvider).doctors(),
            builder: (context, snapshot) {
              final doctors = snapshot.data ?? [];
              return DropdownButtonFormField<int?>(
                initialValue: _doctorId,
                decoration: InputDecoration(labelText: s.t('doctor')),
                items: [
                  DropdownMenuItem<int?>(value: null, child: Text(s.t('none'))),
                  for (final doctor in doctors) DropdownMenuItem<int?>(value: doctor.id, child: Text(doctor.name)),
                ],
                onChanged: (value) => setState(() => _doctorId = value),
              );
            },
          ),
          DateTimePickerField(
            label: s.t('recordedAt'),
            value: _when,
            onChanged: (value) => setState(() => _when = value ?? _when),
          ),
          TextField(controller: _notes, maxLines: 3, decoration: InputDecoration(labelText: s.t('notes'))),
          const SizedBox(height: 12),
          Text('${s.t('duration')}: ${_seconds}s · $_fileName'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _toggleRecord,
                icon: Icon(_recording ? Icons.stop : Icons.mic),
                label: Text(_recording ? s.t('stopRecording') : s.t('startRecording')),
              ),
              OutlinedButton.icon(
                onPressed: _bytes == null ? null : _togglePlay,
                icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                label: Text(_playing ? s.t('stopPlayback') : s.t('playAudio')),
              ),
              OutlinedButton.icon(
                onPressed: _importMp3,
                icon: const Icon(Icons.library_music_outlined),
                label: Text(s.t('importMp3')),
              ),
            ],
          ),
          if (_tempPath != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(s.t('audioReady'))),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _recording ? null : _save, child: Text(s.t('save'))),
        ],
      ),
    );
  }

  String _mimeFor(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.mp3')) return 'audio/mpeg';
    if (lower.endsWith('.wav')) return 'audio/wav';
    if (lower.endsWith('.m4a') || lower.endsWith('.aac')) return 'audio/mp4';
    return 'audio/mpeg';
  }
}

Future<Uint8List?> readLocalPath(String path) async {
  try {
    return await readPickedFile(PlatformFile(name: p.basename(path), size: 0, path: path));
  } catch (_) {
    return null;
  }
}
