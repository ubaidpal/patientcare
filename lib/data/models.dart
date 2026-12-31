import '../core/vitals.dart';

class FamilyMember {
  FamilyMember({
    this.id,
    required this.fullName,
    this.relationship = '',
    this.dateOfBirth,
    this.sex = '',
    this.bloodType = '',
    this.heightCm,
    this.emergencyContact = '',
    this.emergencyPhone = '',
    this.notes = '',
    this.isPrimary = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String fullName;
  final String relationship;
  final String? dateOfBirth;
  final String sex;
  final String bloodType;
  final double? heightCm;
  final String emergencyContact;
  final String emergencyPhone;
  final String notes;
  final bool isPrimary;
  final String createdAt;
  final String updatedAt;

  factory FamilyMember.fromMap(Map<String, Object?> map) {
    return FamilyMember(
      id: map['id'] as int?,
      fullName: map['full_name'] as String? ?? '',
      relationship: map['relationship'] as String? ?? '',
      dateOfBirth: map['date_of_birth'] as String?,
      sex: map['sex'] as String? ?? '',
      bloodType: map['blood_type'] as String? ?? '',
      heightCm: (map['height_cm'] as num?)?.toDouble(),
      emergencyContact: map['emergency_contact'] as String? ?? '',
      emergencyPhone: map['emergency_phone'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      isPrimary: (map['is_primary'] as int? ?? 0) == 1,
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'full_name': fullName,
        'relationship': relationship,
        'date_of_birth': dateOfBirth,
        'sex': sex,
        'blood_type': bloodType,
        'height_cm': heightCm,
        'emergency_contact': emergencyContact,
        'emergency_phone': emergencyPhone,
        'notes': notes,
        'is_primary': isPrimary ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  int? get ageYears {
    if (dateOfBirth == null || dateOfBirth!.isEmpty) return null;
    final dob = DateTime.tryParse(dateOfBirth!);
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }
}

class NamedRecord {
  NamedRecord({
    this.id,
    required this.memberId,
    required this.title,
    this.subtitle = '',
    this.detail = '',
    this.when,
    this.extra = const {},
  });

  final int? id;
  final int memberId;
  final String title;
  final String subtitle;
  final String detail;
  final String? when;
  final Map<String, Object?> extra;
}

class MetricType {
  MetricType({
    this.id,
    required this.name,
    this.unit = '',
    this.category = 'custom',
    this.valueKind = 'number',
    this.referenceLow,
    this.referenceHigh,
    this.secondaryLow,
    this.secondaryHigh,
    this.isSystem = false,
  });

  final int? id;
  final String name;
  final String unit;
  final String category;
  final String valueKind;
  final double? referenceLow;
  final double? referenceHigh;
  final double? secondaryLow;
  final double? secondaryHigh;
  final bool isSystem;

  factory MetricType.fromMap(Map<String, Object?> map) => MetricType(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        unit: map['unit'] as String? ?? '',
        category: map['category'] as String? ?? 'custom',
        valueKind: map['value_kind'] as String? ?? 'number',
        referenceLow: (map['reference_low'] as num?)?.toDouble(),
        referenceHigh: (map['reference_high'] as num?)?.toDouble(),
        secondaryLow: (map['secondary_low'] as num?)?.toDouble(),
        secondaryHigh: (map['secondary_high'] as num?)?.toDouble(),
        isSystem: (map['is_system'] as int? ?? 0) == 1,
      );
}

class HealthMetric {
  HealthMetric({
    this.id,
    required this.memberId,
    required this.metricTypeId,
    this.metricName = '',
    this.unit = '',
    this.value,
    this.valueSecondary,
    this.textValue = '',
    required this.recordedAt,
    this.notes = '',
  });

  final int? id;
  final int memberId;
  final int metricTypeId;
  final String metricName;
  final String unit;
  final double? value;
  final double? valueSecondary;
  final String textValue;
  final String recordedAt;
  final String notes;

  double? get chartValue => value ?? parseBloodPressure(textValue)?.systolic;

  double? get chartSecondary => valueSecondary ?? parseBloodPressure(textValue)?.diastolic;

  String get displayValue {
    final systolic = chartValue;
    final diastolic = chartSecondary;
    if (systolic != null && diastolic != null) {
      return '${formatMetricNumber(systolic)}/${formatMetricNumber(diastolic)} $unit'.trim();
    }
    if (systolic != null) return '${formatMetricNumber(systolic)} $unit'.trim();
    return textValue;
  }

  Map<String, Object?> toFormMap() {
    final pair = chartValue != null && chartSecondary != null
        ? '${formatMetricNumber(chartValue!)}/${formatMetricNumber(chartSecondary!)}'
        : textValue;
    return {
      'id': id,
      'member_id': memberId,
      'metric_type_id': metricTypeId,
      'value': chartValue == null ? '' : formatMetricNumber(chartValue!),
      'value_secondary': chartSecondary == null ? '' : formatMetricNumber(chartSecondary!),
      'bp': pair,
      'text_value': textValue,
      'recorded_at': recordedAt,
      'notes': notes,
    };
  }
}

class LabTest {
  LabTest({
    this.id,
    required this.name,
    this.category = 'general',
    this.defaultUnit = '',
    this.referenceLow,
    this.referenceHigh,
    this.isSystem = false,
  });

  final int? id;
  final String name;
  final String category;
  final String defaultUnit;
  final double? referenceLow;
  final double? referenceHigh;
  final bool isSystem;

  factory LabTest.fromMap(Map<String, Object?> map) => LabTest(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? 'general',
        defaultUnit: map['default_unit'] as String? ?? '',
        referenceLow: (map['reference_low'] as num?)?.toDouble(),
        referenceHigh: (map['reference_high'] as num?)?.toDouble(),
        isSystem: (map['is_system'] as int? ?? 0) == 1,
      );
}

class Doctor {
  Doctor({
    this.id,
    required this.name,
    this.specialty = '',
    this.hospital = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.notes = '',
  });

  final int? id;
  final String name;
  final String specialty;
  final String hospital;
  final String phone;
  final String email;
  final String address;
  final String notes;

  factory Doctor.fromMap(Map<String, Object?> map) => Doctor(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        specialty: map['specialty'] as String? ?? '',
        hospital: map['hospital'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        email: map['email'] as String? ?? '',
        address: map['address'] as String? ?? '',
        notes: map['notes'] as String? ?? '',
      );

  Map<String, Object?> toMap(String now) => {
        if (id != null) 'id': id,
        'name': name,
        'specialty': specialty,
        'hospital': hospital,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
        'updated_at': now,
        if (id == null) 'created_at': now,
      };
}

class MemberSummary {
  MemberSummary({
    required this.measurements,
    required this.labs,
    required this.appointments,
    required this.dosesTaken,
    required this.dosesMissed,
    required this.dosesSkipped,
  });

  final int measurements;
  final int labs;
  final int appointments;
  final int dosesTaken;
  final int dosesMissed;
  final int dosesSkipped;

  int get dosesLogged => dosesTaken + dosesMissed + dosesSkipped;

  String get adherenceLabel {
    if (dosesLogged == 0) return '-';
    final percent = ((dosesTaken / dosesLogged) * 100).round();
    return '$percent%';
  }
}

class DashboardData {
  DashboardData({
    required this.member,
    required this.activeConditions,
    required this.allergies,
    required this.activeMedications,
    required this.todayDoses,
    required this.upcomingAppointments,
    required this.recentMetrics,
    required this.recentLabs,
  });

  final FamilyMember member;
  final List<NamedRecord> activeConditions;
  final List<NamedRecord> allergies;
  final List<NamedRecord> activeMedications;
  final List<NamedRecord> todayDoses;
  final List<NamedRecord> upcomingAppointments;
  final List<HealthMetric> recentMetrics;
  final List<NamedRecord> recentLabs;
}
