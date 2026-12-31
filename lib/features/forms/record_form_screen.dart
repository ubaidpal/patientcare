import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/platform/file_bytes.dart';
import '../../core/vitals.dart';
import '../../data/models.dart';
import '../../shared/date_fields.dart';
import '../../shared/save_feedback.dart';
import '../../state/providers.dart';

enum RecordKind {
  condition,
  symptom,
  allergy,
  medication,
  schedule,
  metric,
  lab,
  appointment,
  procedure,
  note,
  doctor,
  document,
  customMetric,
  customLab,
  reminder,
}

class RecordFormScreen extends ConsumerStatefulWidget {
  const RecordFormScreen({super.key, required this.kind, this.memberId, this.existing});

  final RecordKind kind;
  final int? memberId;
  final Map<String, Object?>? existing;

  @override
  ConsumerState<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends ConsumerState<RecordFormScreen> {
  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _fields = {};
  String? _pickedName;
  List<int>? _pickedBytes;
  String _pickedMime = 'application/octet-stream';
  int? _metricTypeId;
  int? _labTestId;
  int? _medicationId;
  int? _doctorId;
  int? _conditionId;
  bool _flag = true;
  String _status = 'active';
  String _severity = 'moderate';
  String _category = 'other';
  String _repeat = 'none';
  DateTime? _date;
  DateTime? _dateEnd;
  DateTime? _dateTime;
  DateTime? _dateTimeEnd;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  final Set<int> _days = {1, 2, 3, 4, 5, 6, 7};
  String? _error;
  int? _savedMetricTypeId;

  TextEditingController c(String key, [String fallback = '']) {
    return _fields.putIfAbsent(key, () => TextEditingController(text: '${widget.existing?[key] ?? fallback}'));
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _metricTypeId = existing?['metric_type_id'] as int?;
    _labTestId = existing?['lab_test_id'] as int?;
    _medicationId = existing?['medication_id'] as int?;
    _doctorId = existing?['doctor_id'] as int?;
    _conditionId = existing?['condition_id'] as int?;
    _flag = (existing?['reminder_enabled'] as int? ?? existing?['is_active'] as int? ?? existing?['enabled'] as int? ?? 1) == 1;
    _status = '${existing?['status'] ?? _defaultStatus()}';
    _severity = '${existing?['severity'] ?? _defaultSeverity()}';
    _category = '${existing?['category'] ?? 'other'}';
    _repeat = '${existing?['repeat_rule'] ?? 'none'}';
    _hydrateDates();
    final days = '${existing?['days_of_week'] ?? ''}';
    if (days.isNotEmpty) {
      _days
        ..clear()
        ..addAll(days.split(',').map((part) => int.tryParse(part.trim())).whereType<int>());
    }
    final time = '${existing?['time_of_day'] ?? ''}';
    if (time.contains(':')) {
      final parts = time.split(':');
      _time = TimeOfDay(hour: int.tryParse(parts.first) ?? 8, minute: int.tryParse(parts[1]) ?? 0);
    }
    if (widget.kind == RecordKind.document && existing != null) {
      _pickedName = '${existing['file_name'] ?? ''}';
    }
  }

  String _defaultStatus() {
    switch (widget.kind) {
      case RecordKind.appointment:
        return 'scheduled';
      default:
        return 'active';
    }
  }

  String _defaultSeverity() {
    return widget.kind == RecordKind.symptom ? '2' : 'moderate';
  }

  void _hydrateDates() {
    final existing = widget.existing;
    if (existing == null) {
      if (widget.kind == RecordKind.metric ||
          widget.kind == RecordKind.lab ||
          widget.kind == RecordKind.appointment ||
          widget.kind == RecordKind.reminder ||
          widget.kind == RecordKind.symptom) {
        _dateTime = DateTime.now();
      } else if (widget.kind != RecordKind.doctor &&
          widget.kind != RecordKind.customMetric &&
          widget.kind != RecordKind.customLab &&
          widget.kind != RecordKind.schedule) {
        _date = DateTime.now();
      }
      return;
    }
    _date = parseStoredDate('${existing['diagnosed_on'] ?? existing['start_date'] ?? existing['procedure_date'] ?? existing['note_date'] ?? existing['document_date'] ?? ''}');
    _dateEnd = parseStoredDate('${existing['resolved_on'] ?? existing['end_date'] ?? ''}');
    _dateTime = parseStoredDate('${existing['started_at'] ?? existing['recorded_at'] ?? existing['tested_at'] ?? existing['scheduled_at'] ?? existing['remind_at'] ?? existing['note_date'] ?? ''}');
    _dateTimeEnd = parseStoredDate('${existing['ended_at'] ?? ''}');
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      withReadStream: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = await readPickedFile(file);
    _setPicked(file.name, bytes, _mimeFor(file.name, file.extension));
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      _setPicked(file.name, bytes, _mimeFor(file.name, file.name.split('.').last));
    } catch (_) {
      await _pickFile();
    }
  }

  void _setPicked(String name, List<int>? bytes, String mime) {
    if (bytes == null) return;
    setState(() {
      _pickedName = name;
      _pickedBytes = bytes;
      _pickedMime = mime;
      if (c('title').text.isEmpty) c('title').text = name;
    });
  }

  String _mimeFor(String name, String? extension) {
    final ext = (extension ?? name.split('.').last).toLowerCase();
    if (ext == 'pdf') return 'application/pdf';
    if (ext == 'png') return 'image/png';
    if (ext == 'jpg' || ext == 'jpeg') return 'image/jpeg';
    if (ext == 'webp') return 'image/webp';
    return 'application/octet-stream';
  }

  Future<int?> _saveAttachedDocument(int memberId, String title, String category, String notes) async {
    if (_pickedBytes == null || _pickedName == null) return null;
    final now = DateTime.now().toUtc().toIso8601String();
    final repo = ref.read(repositoryProvider);
    final id = await repo.insert('medical_documents', {
      'member_id': memberId,
      'title': title,
      'category': category,
      'file_name': _pickedName,
      'file_path': '',
      'mime_type': _pickedMime,
      'file_size': _pickedBytes!.length,
      'document_date': _date == null ? dateOnlyIso(DateTime.now()) : dateOnlyIso(_date!),
      'notes': notes,
      'created_at': now,
    });
    final path = await ref.read(documentStoreProvider).save(
          documentId: id,
          fileName: _pickedName!,
          bytes: Uint8List.fromList(_pickedBytes!),
        );
    await repo.update('medical_documents', id, {'file_path': path});
    return id;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final saved = await SaveFeedback.run(context, _writeRecord);
    if (saved && mounted) Navigator.pop(context, _savedMetricTypeId);
  }

  Future<bool> _writeRecord() async {
    final repo = ref.read(repositoryProvider);
    final now = DateTime.now().toUtc().toIso8601String();
    final memberId = widget.memberId;
    final s = ref.read(stringsProvider);
    switch (widget.kind) {
      case RecordKind.condition:
        await _upsert('medical_conditions', {
          'member_id': memberId,
          'name': c('name').text.trim(),
          'status': _status,
          'diagnosed_on': _date == null ? null : dateOnlyIso(_date!),
          'resolved_on': _dateEnd == null ? null : dateOnlyIso(_dateEnd!),
          'doctor_id': _doctorId,
          'notes': c('notes').text.trim(),
          'updated_at': now,
        });
      case RecordKind.symptom:
        await _upsert('symptoms', {
          'member_id': memberId,
          'condition_id': _conditionId,
          'name': c('name').text.trim(),
          'severity': int.tryParse(_severity) ?? 1,
          'started_at': dateTimeIso(_dateTime ?? DateTime.now()),
          'ended_at': _dateTimeEnd == null ? null : dateTimeIso(_dateTimeEnd!),
          'notes': c('notes').text.trim(),
          'updated_at': now,
        });
      case RecordKind.allergy:
        await _upsert('allergies', {
          'member_id': memberId,
          'allergen': c('allergen').text.trim(),
          'reaction': c('reaction').text.trim(),
          'severity': _severity,
          'diagnosed_on': _date == null ? null : dateOnlyIso(_date!),
          'notes': c('notes').text.trim(),
          'updated_at': now,
        });
      case RecordKind.medication:
        await _upsert('medications', {
          'member_id': memberId,
          'name': c('name').text.trim(),
          'dosage': c('dosage').text.trim(),
          'unit': c('unit').text.trim(),
          'form': c('form').text.trim(),
          'purpose': c('purpose').text.trim(),
          'instructions': c('instructions').text.trim(),
          'doctor_id': _doctorId,
          'start_date': _date == null ? null : dateOnlyIso(_date!),
          'end_date': _dateEnd == null ? null : dateOnlyIso(_dateEnd!),
          'is_active': _flag ? 1 : 0,
          'updated_at': now,
        });
      case RecordKind.schedule:
        final meds = memberId == null ? <Map<String, Object?>>[] : await repo.listForMember('medications', memberId);
        final medicationId = _medicationId ?? (meds.isEmpty ? null : meds.first['id'] as int);
        if (medicationId == null) {
          setState(() => _error = s.t('addMedication'));
          return false;
        }
        if (_days.isEmpty) {
          setState(() => _error = s.t('chooseDays'));
          return false;
        }
        final id = await _upsert('medication_schedules', {
          'medication_id': medicationId,
          'time_of_day': timeOfDayIso(_time.hour, _time.minute),
          'days_of_week': (_days.toList()..sort()).join(','),
          'dose_amount': c('dose_amount').text.trim(),
          'reminder_enabled': _flag ? 1 : 0,
          'updated_at': now,
        });
        if (_flag) {
          await _scheduleDoseReminders(id, c('dose_amount').text.trim());
        }
      case RecordKind.metric:
        final types = await repo.metricTypes();
        final typeId = _metricTypeId ?? (types.isEmpty ? null : types.first.id);
        if (typeId == null || memberId == null) return false;
        MetricType? selected;
        for (final type in types) {
          if (type.id == typeId) selected = type;
        }
        final pair = selected?.valueKind == 'pair' || (selected?.name.toLowerCase().contains('blood pressure') ?? false);
        final combined = parseBloodPressure(c('bp').text) ?? parseBloodPressure(c('value').text);
        final systolic = combined?.systolic ?? parseMetricNumber(c('value').text);
        final diastolic = combined?.diastolic ?? parseMetricNumber(c('value_secondary').text);
        if (pair && (systolic == null || diastolic == null)) {
          setState(() => _error = s.t('bpRequired'));
          return false;
        }
        if (!pair && systolic == null && c('value').text.trim().isEmpty) {
          setState(() => _error = s.t('required'));
          return false;
        }
        final metricValues = <String, Object?>{
          'member_id': memberId,
          'metric_type_id': typeId,
          'value': systolic,
          'value_secondary': pair ? diastolic : parseMetricNumber(c('value_secondary').text),
          'text_value': pair && systolic != null && diastolic != null
              ? '${formatMetricNumber(systolic)}/${formatMetricNumber(diastolic)}'
              : c('value').text.trim(),
          'recorded_at': dateTimeIso(_dateTime ?? DateTime.now()),
          'notes': c('notes').text.trim(),
        };
        final existingMetricId = widget.existing?['id'] as int?;
        if (existingMetricId == null) {
          metricValues['created_at'] = now;
          await repo.insert('health_metrics', metricValues);
        } else {
          await repo.update('health_metrics', existingMetricId, metricValues);
        }
        _savedMetricTypeId = typeId;
      case RecordKind.lab:
        final tests = await repo.labTests();
        final testId = _labTestId ?? (tests.isEmpty ? null : tests.first.id);
        if (testId == null || memberId == null) return false;
        final existingLabId = widget.existing?['id'] as int?;
        var documentId = widget.existing?['document_id'] as int?;
        if (_pickedBytes != null) {
          documentId = await _saveAttachedDocument(
            memberId,
            c('title').text.trim().isEmpty ? 'Lab report' : c('title').text.trim(),
            'lab',
            c('notes').text.trim(),
          );
        }
        final labValues = <String, Object?>{
          'member_id': memberId,
          'lab_test_id': testId,
          'doctor_id': _doctorId,
          'value': c('value').text.trim(),
          'unit': c('unit').text.trim(),
          'reference_low': double.tryParse(c('reference_low').text.trim()),
          'reference_high': double.tryParse(c('reference_high').text.trim()),
          'tested_at': dateTimeIso(_dateTime ?? DateTime.now()),
          'lab_name': c('lab_name').text.trim(),
          'notes': c('notes').text.trim(),
          'document_id': documentId,
        };
        if (existingLabId == null) {
          labValues['created_at'] = now;
          await repo.insert('lab_results', labValues);
        } else {
          await repo.update('lab_results', existingLabId, labValues);
        }
      case RecordKind.appointment:
        final when = _dateTime ?? DateTime.now().add(const Duration(hours: 1));
        final id = await _upsert('appointments', {
          'member_id': memberId,
          'doctor_id': _doctorId,
          'title': c('title').text.trim(),
          'location': c('location').text.trim(),
          'scheduled_at': dateTimeIso(when),
          'duration_minutes': int.tryParse(c('duration_minutes', '30').text.trim()) ?? 30,
          'status': _status,
          'notes': c('notes').text.trim(),
          'reminder_enabled': _flag ? 1 : 0,
          'updated_at': now,
        });
        if (_flag) {
          await ref.read(notificationProvider).schedule(
                id: 20000 + id,
                title: s.t('appName'),
                body: c('title').text.trim().isEmpty ? s.t('notificationBodyAppt') : c('title').text.trim(),
                when: when.subtract(const Duration(minutes: 30)),
              );
        }
      case RecordKind.procedure:
        await _upsert('medical_procedures', {
          'member_id': memberId,
          'doctor_id': _doctorId,
          'name': c('name').text.trim(),
          'procedure_date': _date == null ? null : dateOnlyIso(_date!),
          'hospital': c('hospital').text.trim(),
          'outcome': c('outcome').text.trim(),
          'notes': c('notes').text.trim(),
          'updated_at': now,
        });
      case RecordKind.note:
        await _upsert('medical_notes', {
          'member_id': memberId,
          'title': c('title').text.trim(),
          'body': c('body').text.trim(),
          'note_date': dateTimeIso(_dateTime ?? DateTime.now()),
          'tags': c('tags').text.trim(),
          'updated_at': now,
        });
      case RecordKind.doctor:
        await repo.saveDoctor(
          Doctor(
            id: widget.existing?['id'] as int?,
            name: c('name').text.trim(),
            specialty: c('specialty').text.trim(),
            hospital: c('hospital').text.trim(),
            phone: c('phone').text.trim(),
            email: c('email').text.trim(),
            address: c('address').text.trim(),
            notes: c('notes').text.trim(),
          ),
        );
      case RecordKind.document:
        if (memberId == null) return false;
        final existingDocId = widget.existing?['id'] as int?;
        if (existingDocId == null && (_pickedBytes == null || _pickedName == null)) {
          setState(() => _error = s.t('noFile'));
          return false;
        }
        if (existingDocId == null) {
          await _saveAttachedDocument(
            memberId,
            c('title').text.trim().isEmpty ? _pickedName! : c('title').text.trim(),
            _category,
            c('notes').text.trim(),
          );
        } else {
          await repo.update('medical_documents', existingDocId, {
            'title': c('title').text.trim().isEmpty ? '${widget.existing?['title'] ?? ''}' : c('title').text.trim(),
            'category': _category,
            'document_date': _date == null ? dateOnlyIso(DateTime.now()) : dateOnlyIso(_date!),
            'notes': c('notes').text.trim(),
          });
          if (_pickedBytes != null && _pickedName != null) {
            final path = await ref.read(documentStoreProvider).save(
                  documentId: existingDocId,
                  fileName: _pickedName!,
                  bytes: Uint8List.fromList(_pickedBytes!),
                );
            await repo.update('medical_documents', existingDocId, {
              'file_name': _pickedName,
              'file_path': path,
              'mime_type': _pickedMime,
              'file_size': _pickedBytes!.length,
            });
          }
        }
      case RecordKind.customMetric:
        await repo.addMetricType(name: c('name').text.trim(), unit: c('unit').text.trim());
      case RecordKind.customLab:
        await repo.addLabTest(
          name: c('name').text.trim(),
          unit: c('unit').text.trim(),
          low: double.tryParse(c('reference_low').text.trim()),
          high: double.tryParse(c('reference_high').text.trim()),
        );
      case RecordKind.reminder:
        final when = _dateTime ?? DateTime.now().add(const Duration(hours: 1));
        final id = await repo.saveReminder({
          'id': widget.existing?['id'],
          'member_id': memberId,
          'related_type': 'custom',
          'title': c('title').text.trim(),
          'body': c('body').text.trim(),
          'remind_at': dateTimeIso(when),
          'repeat_rule': _repeat,
          'enabled': _flag ? 1 : 0,
          'notification_id': 30000 + (widget.existing?['id'] as int? ?? 0),
        });
        if (_flag) {
          await ref.read(notificationProvider).schedule(
                id: 30000 + id,
                title: c('title').text.trim(),
                body: c('body').text.trim(),
                when: when,
                repeatRule: _repeat,
              );
        } else {
          await ref.read(notificationProvider).cancel(30000 + id);
        }
    }
    refreshData(ref);
    return true;
  }

  Future<void> _scheduleDoseReminders(int scheduleId, String dose) async {
    final notifications = ref.read(notificationProvider);
    final time = timeOfDayIso(_time.hour, _time.minute);
    for (final day in _days) {
      await notifications.schedule(
        id: 10000 + (scheduleId * 10) + day,
        title: ref.read(stringsProvider).t('appName'),
        body: dose.isEmpty ? ref.read(stringsProvider).t('notificationBodyMed') : dose,
        when: _nextWeekdayTime(day, _time),
        repeatRule: 'weekly',
      );
    }
    await notifications.schedule(
      id: 10000 + scheduleId,
      title: ref.read(stringsProvider).t('appName'),
      body: time,
      when: _nextTime(time),
    );
  }

  DateTime _nextWeekdayTime(int weekday, TimeOfDay time) {
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    while (when.weekday != weekday || !when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    return when;
  }

  Future<int> _upsert(String table, Map<String, Object?> values) async {
    final repo = ref.read(repositoryProvider);
    final now = DateTime.now().toUtc().toIso8601String();
    final existingId = widget.existing?['id'] as int?;
    if (existingId == null) {
      values['created_at'] = now;
      return repo.insert(table, values);
    }
    await repo.update(table, existingId, values);
    return existingId;
  }

  DateTime _nextTime(String hhmm) {
    final parts = hhmm.split(':');
    final hour = int.tryParse(parts.first) ?? 8;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? s.t('add') : s.t('edit'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ..._buildFields(s.t),
            if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: Text(s.t('save'))),
          ],
        ),
      ),
    );
  }

  Widget field(String Function(String) t, String key, String label, {bool required = false, int maxLines = 1, TextInputType? type, String fallback = ''}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c(key, fallback),
        maxLines: maxLines,
        keyboardType: type,
        decoration: InputDecoration(labelText: label),
        validator: required ? (value) => (value == null || value.trim().isEmpty) ? t('required') : null : null,
      ),
    );
  }

  Widget _doctorPicker(String Function(String) t) {
    return FutureBuilder(
      future: ref.read(repositoryProvider).doctors(),
      builder: (context, snapshot) {
        final doctors = snapshot.data ?? [];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownButtonFormField<int?>(
            initialValue: _doctorId,
            decoration: InputDecoration(labelText: t('doctor')),
            items: [
              DropdownMenuItem<int?>(value: null, child: Text(t('none'))),
              for (final doctor in doctors) DropdownMenuItem<int?>(value: doctor.id, child: Text(doctor.name)),
            ],
            onChanged: (value) => setState(() => _doctorId = value),
          ),
        );
      },
    );
  }

  List<Widget> _buildFields(String Function(String) t) {
    switch (widget.kind) {
      case RecordKind.condition:
        return [
          field(t, 'name', t('conditions'), required: true),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: InputDecoration(labelText: t('status')),
            items: [
              DropdownMenuItem(value: 'active', child: Text(t('active'))),
              DropdownMenuItem(value: 'observation', child: Text(t('observation'))),
              DropdownMenuItem(value: 'resolved', child: Text(t('resolved'))),
            ],
            onChanged: (value) => setState(() => _status = value ?? 'active'),
          ),
          const SizedBox(height: 12),
          DatePickerField(label: t('diagnosedOn'), value: _date, onChanged: (value) => setState(() => _date = value)),
          DatePickerField(label: t('resolvedOn'), value: _dateEnd, onChanged: (value) => setState(() => _dateEnd = value)),
          _doctorPicker(t),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.symptom:
        return [
          field(t, 'name', t('symptoms'), required: true),
          DropdownButtonFormField<String>(
            initialValue: ['1', '2', '3', '4', '5'].contains(_severity) ? _severity : '2',
            decoration: InputDecoration(labelText: t('severity')),
            items: [
              for (final level in const ['1', '2', '3', '4', '5']) DropdownMenuItem(value: level, child: Text(level)),
            ],
            onChanged: (value) => setState(() => _severity = value ?? '2'),
          ),
          const SizedBox(height: 12),
          if (widget.memberId != null)
            FutureBuilder(
              future: ref.read(repositoryProvider).listForMember('medical_conditions', widget.memberId!),
              builder: (context, snapshot) {
                final conditions = snapshot.data ?? [];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<int?>(
                    initialValue: _conditionId,
                    decoration: InputDecoration(labelText: t('relatedCondition')),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(t('none'))),
                      for (final item in conditions) DropdownMenuItem<int?>(value: item['id'] as int, child: Text('${item['name']}')),
                    ],
                    onChanged: (value) => setState(() => _conditionId = value),
                  ),
                );
              },
            ),
          DateTimePickerField(
            label: t('when'),
            value: _dateTime,
            requiredField: true,
            requiredMessage: t('required'),
            onChanged: (value) => setState(() => _dateTime = value),
          ),
          DateTimePickerField(label: t('endedAt'), value: _dateTimeEnd, onChanged: (value) => setState(() => _dateTimeEnd = value)),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.allergy:
        return [
          field(t, 'allergen', t('allergen'), required: true),
          field(t, 'reaction', t('reaction')),
          DropdownButtonFormField<String>(
            initialValue: ['mild', 'moderate', 'high', 'severe'].contains(_severity) ? _severity : 'moderate',
            decoration: InputDecoration(labelText: t('severity')),
            items: [
              DropdownMenuItem(value: 'mild', child: Text(t('mild'))),
              DropdownMenuItem(value: 'moderate', child: Text(t('moderate'))),
              DropdownMenuItem(value: 'high', child: Text(t('high'))),
              DropdownMenuItem(value: 'severe', child: Text(t('severe'))),
            ],
            onChanged: (value) => setState(() => _severity = value ?? 'moderate'),
          ),
          const SizedBox(height: 12),
          DatePickerField(label: t('diagnosedAllergyOn'), value: _date, onChanged: (value) => setState(() => _date = value)),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.medication:
        return [
          field(t, 'name', t('name'), required: true),
          field(t, 'dosage', t('dosage')),
          field(t, 'unit', t('unit')),
          field(t, 'form', t('form')),
          field(t, 'purpose', t('purpose')),
          field(t, 'instructions', t('instructions'), maxLines: 3),
          _doctorPicker(t),
          DatePickerField(label: t('startDate'), value: _date, onChanged: (value) => setState(() => _date = value)),
          DatePickerField(label: t('endDate'), value: _dateEnd, onChanged: (value) => setState(() => _dateEnd = value)),
          SwitchListTile(value: _flag, onChanged: (v) => setState(() => _flag = v), title: Text(t('active'))),
        ];
      case RecordKind.schedule:
        return [
          FutureBuilder(
            future: widget.memberId == null ? Future.value(<Map<String, Object?>>[]) : ref.read(repositoryProvider).listForMember('medications', widget.memberId!),
            builder: (context, snapshot) {
              final meds = snapshot.data ?? [];
              return DropdownButtonFormField<int>(
                initialValue: _medicationId ?? (meds.isEmpty ? null : meds.first['id'] as int),
                decoration: InputDecoration(labelText: t('medications')),
                items: [for (final med in meds) DropdownMenuItem(value: med['id'] as int, child: Text('${med['name']}'))],
                onChanged: (value) => setState(() => _medicationId = value),
              );
            },
          ),
          const SizedBox(height: 12),
          TimePickerField(label: t('scheduleTime'), value: _time, onChanged: (value) => setState(() => _time = value)),
          Text(t('chooseDays')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in {1: t('mon'), 2: t('tue'), 3: t('wed'), 4: t('thu'), 5: t('fri'), 6: t('sat'), 7: t('sun')}.entries)
                FilterChip(
                  label: Text(entry.value),
                  selected: _days.contains(entry.key),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      _days.add(entry.key);
                    } else {
                      _days.remove(entry.key);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          field(t, 'dose_amount', t('freqHint')),
          SwitchListTile(value: _flag, onChanged: (v) => setState(() => _flag = v), title: Text(t('reminder'))),
        ];
      case RecordKind.metric:
        return [
          FutureBuilder(
            future: ref.read(repositoryProvider).metricTypes(),
            builder: (context, snapshot) {
              final types = snapshot.data ?? [];
              MetricType? selected;
              for (final type in types) {
                if (type.id == (_metricTypeId ?? (types.isEmpty ? null : types.first.id))) selected = type;
              }
              if (_metricTypeId == null && types.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || _metricTypeId != null) return;
                  setState(() => _metricTypeId = types.first.id);
                });
              }
              final pair = selected?.valueKind == 'pair' || (selected?.name.toLowerCase().contains('blood pressure') ?? false);
              return Column(
                children: [
                  DropdownButtonFormField<int>(
                    key: ValueKey(_metricTypeId ?? (types.isEmpty ? null : types.first.id)),
                    initialValue: _metricTypeId ?? (types.isEmpty ? null : types.first.id),
                    decoration: InputDecoration(labelText: t('measurements')),
                    items: [for (final type in types) DropdownMenuItem(value: type.id, child: Text('${type.name} (${type.unit})'))],
                    onChanged: (value) => setState(() => _metricTypeId = value),
                  ),
                  const SizedBox(height: 12),
                  if (pair) ...[
                    field(t, 'bp', t('bpCombined'), type: TextInputType.text),
                    field(t, 'value', t('systolic'), type: TextInputType.number, required: false),
                    field(t, 'value_secondary', t('diastolic'), type: TextInputType.number),
                  ] else
                    field(t, 'value', t('value'), type: TextInputType.number, required: true),
                ],
              );
            },
          ),
          DateTimePickerField(
            label: t('recordedAt'),
            value: _dateTime,
            requiredField: true,
            requiredMessage: t('required'),
            onChanged: (value) => setState(() => _dateTime = value),
          ),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.lab:
        return [
          FutureBuilder(
            future: ref.read(repositoryProvider).labTests(),
            builder: (context, snapshot) {
              final tests = snapshot.data ?? [];
              return DropdownButtonFormField<int>(
                initialValue: _labTestId ?? (tests.isEmpty ? null : tests.first.id),
                decoration: InputDecoration(labelText: t('labTest')),
                items: [for (final test in tests) DropdownMenuItem(value: test.id, child: Text(test.name))],
                onChanged: (value) {
                  LabTest? match;
                  for (final test in tests) {
                    if (test.id == value) match = test;
                  }
                  setState(() {
                    _labTestId = value;
                    if (match != null) {
                      if (c('unit').text.isEmpty) c('unit').text = match.defaultUnit;
                      if (c('reference_low').text.isEmpty && match.referenceLow != null) {
                        c('reference_low').text = '${match.referenceLow}';
                      }
                      if (c('reference_high').text.isEmpty && match.referenceHigh != null) {
                        c('reference_high').text = '${match.referenceHigh}';
                      }
                    }
                  });
                },
              );
            },
          ),
          const SizedBox(height: 12),
          field(t, 'value', t('value'), required: true),
          field(t, 'unit', t('unit')),
          field(t, 'reference_low', t('referenceLow'), type: TextInputType.number),
          field(t, 'reference_high', t('referenceHigh'), type: TextInputType.number),
          field(t, 'lab_name', t('labName')),
          _doctorPicker(t),
          DateTimePickerField(
            label: t('testedAt'),
            value: _dateTime,
            requiredField: true,
            requiredMessage: t('required'),
            onChanged: (value) => setState(() => _dateTime = value),
          ),
          field(t, 'notes', t('notes'), maxLines: 3),
          Text(t('attachReport')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(onPressed: _pickFile, icon: const Icon(Icons.attach_file), label: Text(_pickedName ?? t('pickFile'))),
              OutlinedButton.icon(onPressed: () => _pickImage(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: Text(t('camera'))),
              OutlinedButton.icon(onPressed: () => _pickImage(ImageSource.gallery), icon: const Icon(Icons.photo_outlined), label: Text(t('gallery'))),
            ],
          ),
          const SizedBox(height: 12),
        ];
      case RecordKind.appointment:
        return [
          field(t, 'title', t('appointments'), required: true),
          field(t, 'location', t('location')),
          _doctorPicker(t),
          DateTimePickerField(
            label: t('when'),
            value: _dateTime,
            requiredField: true,
            requiredMessage: t('required'),
            onChanged: (value) => setState(() => _dateTime = value),
          ),
          field(t, 'duration_minutes', t('duration'), type: TextInputType.number, fallback: '30'),
          DropdownButtonFormField<String>(
            initialValue: ['scheduled', 'completed', 'cancelled'].contains(_status) ? _status : 'scheduled',
            decoration: InputDecoration(labelText: t('appointmentStatus')),
            items: [
              DropdownMenuItem(value: 'scheduled', child: Text(t('scheduled'))),
              DropdownMenuItem(value: 'completed', child: Text(t('completed'))),
              DropdownMenuItem(value: 'cancelled', child: Text(t('cancelled'))),
            ],
            onChanged: (value) => setState(() => _status = value ?? 'scheduled'),
          ),
          const SizedBox(height: 12),
          field(t, 'notes', t('notes'), maxLines: 3),
          SwitchListTile(value: _flag, onChanged: (v) => setState(() => _flag = v), title: Text(t('reminder'))),
        ];
      case RecordKind.procedure:
        return [
          field(t, 'name', t('procedure'), required: true),
          DatePickerField(label: t('procedureDate'), value: _date, onChanged: (value) => setState(() => _date = value)),
          field(t, 'hospital', t('hospital')),
          _doctorPicker(t),
          field(t, 'outcome', t('outcome')),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.note:
        return [
          field(t, 'title', t('notes'), required: true),
          field(t, 'body', t('body'), maxLines: 5),
          DateTimePickerField(label: t('noteDate'), value: _dateTime ?? DateTime.now(), onChanged: (value) => setState(() => _dateTime = value)),
          field(t, 'tags', t('category')),
        ];
      case RecordKind.doctor:
        return [
          field(t, 'name', t('name'), required: true),
          field(t, 'specialty', t('specialty')),
          field(t, 'hospital', t('hospital')),
          field(t, 'phone', t('phone'), type: TextInputType.phone),
          field(t, 'email', t('email'), type: TextInputType.emailAddress),
          field(t, 'address', t('address')),
          field(t, 'notes', t('notes'), maxLines: 3),
        ];
      case RecordKind.document:
        return [
          field(t, 'title', t('documentTitle')),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(labelText: t('category')),
            items: [
              DropdownMenuItem(value: 'prescription', child: Text(t('prescription'))),
              DropdownMenuItem(value: 'lab', child: Text(t('labReport'))),
              DropdownMenuItem(value: 'discharge', child: Text(t('discharge'))),
              DropdownMenuItem(value: 'history', child: Text(t('historyDoc'))),
              DropdownMenuItem(value: 'other', child: Text(t('other'))),
            ],
            onChanged: (value) => setState(() => _category = value ?? 'other'),
          ),
          const SizedBox(height: 12),
          DatePickerField(label: t('documentDate'), value: _date, onChanged: (value) => setState(() => _date = value)),
          field(t, 'notes', t('notes'), maxLines: 3),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(onPressed: _pickFile, icon: const Icon(Icons.attach_file), label: Text(_pickedName ?? t('pickFile'))),
              OutlinedButton.icon(onPressed: () => _pickImage(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: Text(t('camera'))),
              OutlinedButton.icon(onPressed: () => _pickImage(ImageSource.gallery), icon: const Icon(Icons.photo_outlined), label: Text(t('gallery'))),
            ],
          ),
        ];
      case RecordKind.customMetric:
        return [field(t, 'name', t('name'), required: true), field(t, 'unit', t('unit'))];
      case RecordKind.customLab:
        return [
          field(t, 'name', t('name'), required: true),
          field(t, 'unit', t('unit')),
          field(t, 'reference_low', t('referenceLow'), type: TextInputType.number),
          field(t, 'reference_high', t('referenceHigh'), type: TextInputType.number),
        ];
      case RecordKind.reminder:
        return [
          field(t, 'title', t('customReminder'), required: true),
          field(t, 'body', t('body'), maxLines: 3),
          DateTimePickerField(
            label: t('when'),
            value: _dateTime,
            requiredField: true,
            requiredMessage: t('required'),
            onChanged: (value) => setState(() => _dateTime = value),
          ),
          DropdownButtonFormField<String>(
            initialValue: _repeat,
            decoration: InputDecoration(labelText: t('repeat')),
            items: [
              DropdownMenuItem(value: 'none', child: Text(t('repeatNone'))),
              DropdownMenuItem(value: 'daily', child: Text(t('repeatDaily'))),
              DropdownMenuItem(value: 'weekly', child: Text(t('repeatWeekly'))),
            ],
            onChanged: (value) => setState(() => _repeat = value ?? 'none'),
          ),
          SwitchListTile(value: _flag, onChanged: (v) => setState(() => _flag = v), title: Text(t('reminder'))),
        ];
    }
  }
}
