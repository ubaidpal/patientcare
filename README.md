# PatientCare

Offline-first family health record app for Android, iOS, web, and Huawei phones.

PatientCare stores personal and family medical records on the device. It is a tracking and record-keeping tool. It does not diagnose conditions, recommend medicines, change doses, or suggest treatment.

The original brief used the names PatientCare and FatherCare. This build uses **PatientCare** because the records belong to any family member.

## Why Flutter

The first specification mentioned React Native. Flutter is used here because one codebase can ship Android, iOS, web, and Huawei Android builds with local SQLite, local notifications, and device file storage.

Huawei phones that still run Android-compatible EMUI or HarmonyOS can install the Android APK or AAB. Local reminders do not depend on Google Play Services. HarmonyOS NEXT devices that cannot install Android packages should use the web build in the device browser.

## Features

- Family member profiles and individual dashboards
- Conditions, symptoms, allergies, notes, and procedure history
- Medications, schedules, taken / missed / skipped logs, and local reminders
- Generic and custom health measurements with history charts
- Laboratory tests, reference ranges, attached reports, and trend charts
- Doctors, hospitals, appointments, and custom reminders
- Medical documents stored in app storage, including camera or gallery photos
- Date and time pickers for every dated record
- Monthly and yearly recorded-activity summaries
- PDF and CSV reports
- Encrypted backup and restore
- Optional PIN lock and biometrics
- English and Urdu, including right-to-left layout

## Architecture

- Flutter and Dart
- SQLite as the only database
- No backend, cloud database, REST API, or AI service
- Feature folders for home, family, health, schedule, records, lock, and settings
- Repository access over a versioned SQLite schema

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/DATABASE.md](docs/DATABASE.md).

## Privacy and data loss

- Core features work offline.
- Records stay in local SQLite storage.
- Documents are stored in protected app storage, with a database copy so web restore still works.
- Backups are encrypted with a password you choose. Keep the file and password safe.
- Uninstalling the app, clearing browser storage, or losing the device without a backup can permanently delete records.
- Do not put medical details in screenshots or logs.

## Setup

Install Flutter 3.50 or later, then:

```bash
cd patientcare
flutter pub get
dart run sqflite_common_ffi_web:setup
```

### Run

```bash
flutter run
flutter run -d chrome
flutter run -d android
```

iOS builds require a Mac with Xcode.

### Tests

```bash
flutter analyze
flutter test
```

### Production builds

Android / Huawei:

```bash
flutter build apk --release
flutter build appbundle --release
```

Install the APK on Huawei through the device file manager or AppGallery-compatible sideload flow. Grant notification and biometric permissions when asked.

iOS:

```bash
flutter build ipa --release
```

Web:

```bash
flutter build web --release
```

Serve the `build/web` folder from any static host. The web build keeps SQLite in the browser. Clearing site data deletes records unless you restored from backup.

## Medical safety

Recorded values and charts show history only. Reference ranges stored with lab results are the ranges you entered or the catalog defaults. They are not clinical conclusions.

## Build notes

- Android minimum SDK is 24 so more Huawei and older Android phones can install the app.
- Exact alarms are requested for medicine reminders. Some Android versions ask the user to allow alarms.
- Web reminders appear inside the app. System notifications are used on Android, iOS, and Huawei.
- Biometric unlock is skipped on the web; PIN lock still works.
