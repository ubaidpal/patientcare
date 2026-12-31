import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/health_repository.dart';
import '../../data/models.dart';
import '../dates.dart';

class ReportExporter {
  ReportExporter(this.repository);

  final HealthRepository repository;

  Future<String> memberCsv(int memberId) async {
    final member = await repository.member(memberId);
    if (member == null) return '';
    final rows = <List<String>>[
      ['section', 'title', 'detail', 'when', 'notes'],
    ];
    Future<void> add(String section, String table, String titleKey, {String detailKey = 'notes', String whenKey = ''}) async {
      final items = await repository.listForMember(table, memberId);
      for (final item in items) {
        rows.add([
          section,
          '${item[titleKey] ?? ''}',
          '${item[detailKey] ?? ''}',
          whenKey.isEmpty ? '' : formatExportDateTime('${item[whenKey] ?? ''}'),
          '${item['notes'] ?? ''}',
        ]);
      }
    }

    await add('condition', 'medical_conditions', 'name', detailKey: 'status', whenKey: 'diagnosed_on');
    await add('symptom', 'symptoms', 'name', detailKey: 'severity', whenKey: 'started_at');
    await add('allergy', 'allergies', 'allergen', detailKey: 'reaction');
    await add('medication', 'medications', 'name', detailKey: 'dosage', whenKey: 'start_date');
    await add('lab', 'lab_results', 'value', detailKey: 'unit', whenKey: 'tested_at');
    await add('appointment', 'appointments', 'title', detailKey: 'location', whenKey: 'scheduled_at');
    await add('procedure', 'medical_procedures', 'name', detailKey: 'hospital', whenKey: 'procedure_date');
    await add('note', 'medical_notes', 'title', detailKey: 'body', whenKey: 'note_date');
    await add('document', 'medical_documents', 'title', detailKey: 'category', whenKey: 'document_date');
    final logs = await repository.adherenceLogs(memberId, limit: 200);
    for (final log in logs) {
      rows.add(['adherence', '${log['med_name'] ?? ''}', '${log['status'] ?? ''}', formatExportDateTime('${log['scheduled_at'] ?? ''}'), '${log['notes'] ?? ''}']);
    }
    final metrics = await repository.metrics(memberId);
    for (final metric in metrics) {
      rows.add(['measurement', metric.metricName, metric.displayValue, formatExportDateTime(metric.recordedAt), metric.notes]);
    }
    return const ListToCsvConverter().convert(rows);
  }

  Future<Uint8List> memberPdf(int memberId) async {
    final member = await repository.member(memberId);
    if (member == null) {
      return Uint8List(0);
    }
    final dashboard = await repository.dashboard(memberId);
    final metrics = await repository.metrics(memberId);
    final doc = pw.Document();
    final generated = formatExportNow();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text('PatientCare health record', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('This report lists recorded values only. It is not a diagnosis or treatment plan.'),
          pw.SizedBox(height: 12),
          pw.Text(member.fullName, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.Text('Relationship: ${member.relationship}'),
          pw.Text('Date of birth: ${member.dateOfBirth == null || member.dateOfBirth!.isEmpty ? '-' : formatExportDateTime(member.dateOfBirth)}'),
          pw.Text('Blood type: ${member.bloodType.isEmpty ? '-' : member.bloodType}'),
          pw.Text('Generated on $generated'),
          pw.SizedBox(height: 16),
          _section('Conditions', dashboard?.activeConditions ?? const []),
          _section('Allergies', dashboard?.allergies ?? const []),
          _section('Active medications', dashboard?.activeMedications ?? const []),
          _section('Recent labs', dashboard?.recentLabs ?? const []),
          pw.Header(level: 1, text: 'Recorded activity'),
          pw.Text('These counts are recorded activity only. They are not a diagnosis or treatment summary.'),
          pw.SizedBox(height: 8),
          pw.Header(level: 1, text: 'Measurements'),
          if (metrics.isEmpty) pw.Text('None recorded.'),
          ...metrics.map((m) => pw.Bullet(text: '${m.metricName}: ${m.displayValue} (${formatExportDateTime(m.recordedAt)})')),
        ],
      ),
    );
    return doc.save();
  }

  pw.Widget _section(String title, List<NamedRecord> items) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Header(level: 1, text: title),
        if (items.isEmpty) pw.Text('None recorded.'),
        ...items.map((item) => pw.Bullet(text: '${item.title} ${item.subtitle} ${formatExportDateTime(item.when)}'.trim())),
        pw.SizedBox(height: 8),
      ],
    );
  }

  String encodeBytes(Uint8List bytes) => base64Encode(bytes);
}
