# PatientCare architecture

PatientCare is a local-only Flutter application. Every core workflow reads and writes SQLite on the device.

## Layers

1. **UI** — bottom navigation for Home, Family, Health, Schedule, and Records, plus member dashboards, date pickers, and record forms.
2. **State** — Riverpod providers for locale, selected member, lock state, and a refresh counter.
3. **Repository** — `HealthRepository` owns SQL access and cascading deletes.
4. **Storage** — SQLite for structured records; document bytes in app storage and `document_blobs`.
5. **Device services** — local notifications, biometrics, file picking, share/download.

## Platform split

| Concern | Android / Huawei | iOS | Web |
| --- | --- | --- | --- |
| Database | sqflite | sqflite | sqflite_common_ffi_web |
| Documents | app documents directory + blob copy | same | blob table |
| Reminders | local notifications | local notifications | in-app schedule list |
| App lock | PIN and optional biometrics | PIN and Face ID / Touch ID | PIN |
| Export | share sheet | share sheet | download fallback |

Conditional imports keep `dart:io` and `dart:html` out of the shared UI.

## Safety rules

The app never infers a diagnosis from measurements or lab values. Charts plot recorded numbers. Lab screens show the stored value and the stored or catalog reference range as history, not as an interpretation.

## Backup

Backup dumps every table to JSON, including document blobs as base64, then encrypts the payload with AES-GCM and a PBKDF2-derived key. Restore decrypts, replaces local tables, and reloads the UI.

## Localization

`AppStrings` holds English and Urdu maps. Urdu switches the app to RTL.
