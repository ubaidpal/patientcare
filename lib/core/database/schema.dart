const schemaVersion = 5;

const createStatements = <String>[
  '''
CREATE TABLE family_members (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name TEXT NOT NULL,
  relationship TEXT NOT NULL DEFAULT '',
  date_of_birth TEXT,
  sex TEXT NOT NULL DEFAULT '',
  blood_type TEXT NOT NULL DEFAULT '',
  height_cm REAL,
  emergency_contact TEXT NOT NULL DEFAULT '',
  emergency_phone TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  is_primary INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
''',
  '''
CREATE TABLE doctors (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  specialty TEXT NOT NULL DEFAULT '',
  hospital TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
''',
  '''
CREATE TABLE medical_conditions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'active',
  diagnosed_on TEXT,
  resolved_on TEXT,
  doctor_id INTEGER,
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE symptoms (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  condition_id INTEGER,
  name TEXT NOT NULL,
  severity INTEGER NOT NULL DEFAULT 1,
  started_at TEXT,
  ended_at TEXT,
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (condition_id) REFERENCES medical_conditions(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE allergies (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  allergen TEXT NOT NULL,
  reaction TEXT NOT NULL DEFAULT '',
  severity TEXT NOT NULL DEFAULT 'moderate',
  diagnosed_on TEXT,
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE medications (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  dosage TEXT NOT NULL DEFAULT '',
  unit TEXT NOT NULL DEFAULT '',
  form TEXT NOT NULL DEFAULT '',
  purpose TEXT NOT NULL DEFAULT '',
  doctor_id INTEGER,
  start_date TEXT,
  end_date TEXT,
  instructions TEXT NOT NULL DEFAULT '',
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE medication_schedules (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  medication_id INTEGER NOT NULL,
  time_of_day TEXT NOT NULL,
  days_of_week TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
  dose_amount TEXT NOT NULL DEFAULT '',
  reminder_enabled INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE medication_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  schedule_id INTEGER,
  medication_id INTEGER NOT NULL,
  member_id INTEGER NOT NULL,
  scheduled_at TEXT NOT NULL,
  taken_at TEXT,
  status TEXT NOT NULL DEFAULT 'taken',
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  FOREIGN KEY (schedule_id) REFERENCES medication_schedules(id) ON DELETE SET NULL,
  FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE metric_types (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  unit TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'custom',
  value_kind TEXT NOT NULL DEFAULT 'number',
  reference_low REAL,
  reference_high REAL,
  secondary_low REAL,
  secondary_high REAL,
  is_system INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
)
''',
  '''
CREATE TABLE health_metrics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  metric_type_id INTEGER NOT NULL,
  value REAL,
  value_secondary REAL,
  text_value TEXT NOT NULL DEFAULT '',
  recorded_at TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (metric_type_id) REFERENCES metric_types(id) ON DELETE RESTRICT
)
''',
  '''
CREATE TABLE lab_tests (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'general',
  default_unit TEXT NOT NULL DEFAULT '',
  reference_low REAL,
  reference_high REAL,
  is_system INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
)
''',
  '''
CREATE TABLE lab_results (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  lab_test_id INTEGER NOT NULL,
  doctor_id INTEGER,
  value TEXT NOT NULL DEFAULT '',
  unit TEXT NOT NULL DEFAULT '',
  reference_low REAL,
  reference_high REAL,
  tested_at TEXT NOT NULL,
  lab_name TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  document_id INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (lab_test_id) REFERENCES lab_tests(id) ON DELETE RESTRICT,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL,
  FOREIGN KEY (document_id) REFERENCES medical_documents(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE appointments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  doctor_id INTEGER,
  title TEXT NOT NULL,
  location TEXT NOT NULL DEFAULT '',
  scheduled_at TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 30,
  status TEXT NOT NULL DEFAULT 'scheduled',
  notes TEXT NOT NULL DEFAULT '',
  reminder_enabled INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE reminders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER,
  related_type TEXT NOT NULL DEFAULT 'custom',
  related_id INTEGER,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  remind_at TEXT NOT NULL,
  repeat_rule TEXT NOT NULL DEFAULT 'none',
  enabled INTEGER NOT NULL DEFAULT 1,
  notification_id INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE medical_documents (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  title TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'other',
  file_name TEXT NOT NULL,
  file_path TEXT NOT NULL DEFAULT '',
  mime_type TEXT NOT NULL DEFAULT 'application/octet-stream',
  file_size INTEGER NOT NULL DEFAULT 0,
  document_date TEXT,
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE document_blobs (
  document_id INTEGER PRIMARY KEY,
  bytes BLOB NOT NULL,
  FOREIGN KEY (document_id) REFERENCES medical_documents(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE doctor_audio (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  doctor_id INTEGER,
  title TEXT NOT NULL,
  recorded_at TEXT NOT NULL,
  duration_seconds INTEGER NOT NULL DEFAULT 0,
  file_name TEXT NOT NULL,
  file_path TEXT NOT NULL DEFAULT '',
  mime_type TEXT NOT NULL DEFAULT 'audio/mpeg',
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE audio_blobs (
  audio_id INTEGER PRIMARY KEY,
  bytes BLOB NOT NULL,
  FOREIGN KEY (audio_id) REFERENCES doctor_audio(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE medical_procedures (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  doctor_id INTEGER,
  name TEXT NOT NULL,
  procedure_date TEXT,
  hospital TEXT NOT NULL DEFAULT '',
  outcome TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
)
''',
  '''
CREATE TABLE medical_notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  member_id INTEGER NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  note_date TEXT NOT NULL,
  tags TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
)
''',
  '''
CREATE TABLE app_settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
)
''',
];

const indexStatements = <String>[
  'CREATE INDEX idx_conditions_member ON medical_conditions(member_id)',
  'CREATE INDEX idx_symptoms_member ON symptoms(member_id)',
  'CREATE INDEX idx_allergies_member ON allergies(member_id)',
  'CREATE INDEX idx_medications_member ON medications(member_id)',
  'CREATE INDEX idx_schedules_medication ON medication_schedules(medication_id)',
  'CREATE INDEX idx_logs_member ON medication_logs(member_id, scheduled_at)',
  'CREATE INDEX idx_metrics_member ON health_metrics(member_id, recorded_at)',
  'CREATE INDEX idx_labs_member ON lab_results(member_id, tested_at)',
  'CREATE INDEX idx_appointments_when ON appointments(scheduled_at)',
  'CREATE INDEX idx_reminders_when ON reminders(remind_at)',
  'CREATE INDEX idx_documents_member ON medical_documents(member_id)',
  'CREATE INDEX idx_procedures_member ON medical_procedures(member_id)',
  'CREATE INDEX idx_notes_member ON medical_notes(member_id, note_date)',
  'CREATE INDEX idx_audio_member ON doctor_audio(member_id, recorded_at)',
];

const seedMetricTypes = <Map<String, Object?>>[
  {'name': 'Weight', 'unit': 'kg', 'category': 'body', 'value_kind': 'number'},
  {'name': 'Height', 'unit': 'cm', 'category': 'body', 'value_kind': 'number'},
  {'name': 'BMI', 'unit': 'kg/m²', 'category': 'body', 'value_kind': 'number', 'reference_low': 18.5, 'reference_high': 24.9},
  {'name': 'Blood pressure', 'unit': 'mmHg', 'category': 'vitals', 'value_kind': 'pair', 'reference_low': 90.0, 'reference_high': 139.0, 'secondary_low': 60.0, 'secondary_high': 89.0},
  {'name': 'Heart rate', 'unit': 'bpm', 'category': 'vitals', 'value_kind': 'number', 'reference_low': 60.0, 'reference_high': 100.0},
  {'name': 'Temperature', 'unit': '°C', 'category': 'vitals', 'value_kind': 'number', 'reference_low': 36.1, 'reference_high': 37.2},
  {'name': 'Oxygen saturation', 'unit': '%', 'category': 'vitals', 'value_kind': 'number', 'reference_low': 95.0, 'reference_high': 100.0},
  {'name': 'Blood glucose', 'unit': 'mg/dL', 'category': 'vitals', 'value_kind': 'number', 'reference_low': 70.0, 'reference_high': 180.0},
  {'name': 'Respiratory rate', 'unit': 'breaths/min', 'category': 'vitals', 'value_kind': 'number', 'reference_low': 12.0, 'reference_high': 20.0},
];

const seedLabTests = <Map<String, Object?>>[
  {'name': 'Hemoglobin', 'category': 'blood', 'default_unit': 'g/dL', 'reference_low': 12.0, 'reference_high': 17.5},
  {'name': 'White blood cells', 'category': 'blood', 'default_unit': '10^9/L', 'reference_low': 4.0, 'reference_high': 11.0},
  {'name': 'Platelets', 'category': 'blood', 'default_unit': '10^9/L', 'reference_low': 150.0, 'reference_high': 450.0},
  {'name': 'Fasting glucose', 'category': 'chemistry', 'default_unit': 'mg/dL', 'reference_low': 70.0, 'reference_high': 99.0},
  {'name': 'HbA1c', 'category': 'chemistry', 'default_unit': '%', 'reference_low': 4.0, 'reference_high': 5.6},
  {'name': 'Creatinine', 'category': 'chemistry', 'default_unit': 'mg/dL', 'reference_low': 0.6, 'reference_high': 1.3},
  {'name': 'ALT', 'category': 'liver', 'default_unit': 'U/L', 'reference_low': 7.0, 'reference_high': 56.0},
  {'name': 'TSH', 'category': 'thyroid', 'default_unit': 'mIU/L', 'reference_low': 0.4, 'reference_high': 4.0},
  {'name': 'Total cholesterol', 'category': 'lipids', 'default_unit': 'mg/dL', 'reference_low': 0.0, 'reference_high': 200.0},
  {'name': 'Vitamin D', 'category': 'vitamins', 'default_unit': 'ng/mL', 'reference_low': 20.0, 'reference_high': 50.0},
];

const backupTables = <String>[
  'family_members',
  'doctors',
  'doctor_audio',
  'audio_blobs',
  'medical_conditions',
  'symptoms',
  'allergies',
  'medications',
  'medication_schedules',
  'medication_logs',
  'metric_types',
  'health_metrics',
  'lab_tests',
  'lab_results',
  'appointments',
  'reminders',
  'medical_documents',
  'document_blobs',
  'medical_procedures',
  'medical_notes',
  'app_settings',
];
