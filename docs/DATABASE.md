# PatientCare database

SQLite schema version 2. Foreign keys are enabled on every open. Version 2 adds `lab_results.document_id` so a laboratory result can keep its attached report.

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
- `medical_procedures`
- `medical_notes`
- `app_settings`

Member-owned tables use `ON DELETE CASCADE`. Catalog tables `metric_types` and `lab_tests` are restricted so recorded history cannot lose its type.

## Generic records

Conditions, symptoms, measurements, and lab tests are named records. The catalog is seeded with common measurement types and lab tests, and users can add custom types. Nothing in the schema is specific to one disease.

## Migrations

`openAppDatabase` sets `schemaVersion` and applies `onUpgrade` steps in order. Version 1 creates the full schema and seeds catalogs. Version 2 adds the optional lab report document link.

## Timestamps

Created, updated, and event times are stored as ISO-8601 strings.
