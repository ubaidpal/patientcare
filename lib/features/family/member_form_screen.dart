import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../data/models.dart';
import '../../shared/date_fields.dart';
import '../../shared/save_feedback.dart';
import '../../state/providers.dart';

class MemberFormScreen extends ConsumerStatefulWidget {
  const MemberFormScreen({super.key, this.member});

  final FamilyMember? member;

  @override
  ConsumerState<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends ConsumerState<MemberFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _relationship;
  late final TextEditingController _height;
  late final TextEditingController _contact;
  late final TextEditingController _phone;
  late final TextEditingController _notes;
  DateTime? _dob;
  String _sex = '';
  String _blood = '';
  late bool _primary;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    _name = TextEditingController(text: m?.fullName ?? '');
    _relationship = TextEditingController(text: m?.relationship ?? '');
    _dob = parseStoredDate(m?.dateOfBirth);
    _sex = m?.sex ?? '';
    _blood = m?.bloodType ?? '';
    _height = TextEditingController(text: m?.heightCm?.toString() ?? '');
    _contact = TextEditingController(text: m?.emergencyContact ?? '');
    _phone = TextEditingController(text: m?.emergencyPhone ?? '');
    _notes = TextEditingController(text: m?.notes ?? '');
    _primary = m?.isPrimary ?? false;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final now = DateTime.now().toUtc().toIso8601String();
    await SaveFeedback.run(context, () {
      return ref.read(repositoryProvider).saveMember(
            FamilyMember(
              id: widget.member?.id,
              fullName: _name.text.trim(),
              relationship: _relationship.text.trim(),
              dateOfBirth: _dob == null ? null : dateOnlyIso(_dob!),
              sex: _sex,
              bloodType: _blood,
              heightCm: double.tryParse(_height.text.trim()),
              emergencyContact: _contact.text.trim(),
              emergencyPhone: _phone.text.trim(),
              notes: _notes.text.trim(),
              isPrimary: _primary,
              createdAt: widget.member?.createdAt ?? now,
              updatedAt: now,
            ),
          );
    });
    refreshData(ref);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.member == null ? s.t('addMember') : s.t('editMember'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: s.t('name')),
              validator: (value) => (value == null || value.trim().isEmpty) ? s.t('required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _relationship, decoration: InputDecoration(labelText: s.t('relationship'))),
            const SizedBox(height: 12),
            DatePickerField(
              label: s.t('dateOfBirth'),
              value: _dob,
              lastDate: DateTime.now(),
              onChanged: (value) => setState(() => _dob = value),
            ),
            DropdownButtonFormField<String>(
              initialValue: const ['male', 'female', 'other', 'unspecified'].contains(_sex) ? _sex : null,
              decoration: InputDecoration(labelText: s.t('sex')),
              items: [
                DropdownMenuItem(value: 'male', child: Text(s.t('male'))),
                DropdownMenuItem(value: 'female', child: Text(s.t('female'))),
                DropdownMenuItem(value: 'other', child: Text(s.t('other'))),
                DropdownMenuItem(value: 'unspecified', child: Text(s.t('unspecified'))),
              ],
              onChanged: (value) => setState(() => _sex = value ?? ''),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown'].contains(_blood) ? _blood : null,
              decoration: InputDecoration(labelText: s.t('bloodType')),
              items: [
                for (final group in const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown'])
                  DropdownMenuItem(value: group, child: Text(group)),
              ],
              onChanged: (value) => setState(() => _blood = value ?? ''),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _height, decoration: InputDecoration(labelText: s.t('height')), keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextFormField(controller: _contact, decoration: InputDecoration(labelText: s.t('emergencyContact'))),
            const SizedBox(height: 12),
            TextFormField(controller: _phone, decoration: InputDecoration(labelText: s.t('emergencyPhone')), keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextFormField(controller: _notes, decoration: InputDecoration(labelText: s.t('notes')), maxLines: 3),
            SwitchListTile(
              value: _primary,
              onChanged: (value) => setState(() => _primary = value),
              title: Text(s.t('primaryMember')),
            ),
            FilledButton(onPressed: _save, child: Text(s.t('save'))),
          ],
        ),
      ),
    );
  }
}
