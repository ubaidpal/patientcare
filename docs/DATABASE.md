# PatientCare database

SQLite schema version 5. Foreign keys are enabled on every open. Version 2 adds `lab_results.document_id` so a laboratory result can keep its attached report. Version 3 adds tracking-range columns on `metric_types` so charts can mark high or low recorded values. Version 4 updates those ranges so 120/80 stays in the normal blood pressure band. Version 5 adds doctor visit audio records and audio file blobs.

## Tables

- `family_members`
- `doctors`
- `medical_conditions`
- `symptoms`
- `allergies`
- `medications`
- `medication_schedules`
- `medication_logs`
- `metric_types`
- `health_metrics`
- `lab_tests`
- `lab_results`
- `appointments`
- `reminders`
- `medical_documents`
- `document_blobs`
- `doctor_audio`
- `audio_blobs`
- `medical_procedures`
- `medical_notes`
- `app_settings`

Member-owned tables use `ON DELETE CASCADE`. Catalog tables `metric_types` and `lab_tests` are restricted so recorded history cannot lose its type.

## Generic records

Conditions, symptoms, measurements, and lab tests are named records. The catalog is seeded with common measurement types and lab tests, and users can add custom types. Nothing in the schema is specific to one disease.

## Migrations

`openAppDatabase` sets `schemaVersion` and applies `onUpgrade` steps in order. Version 1 creates the full schema and seeds catalogs. Version 2 adds the optional lab report document link. Version 3 adds measurement tracking ranges used by charts and alerts. Version 4 updates blood pressure and glucose chart ranges to WHO hypertension thresholds and common glucose alert levels. Version 5 adds doctor visit audio tables.

## Timestamps

Created, updated, and event times are stored as ISO-8601 strings.
