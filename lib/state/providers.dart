import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../core/backup/backup_service.dart';
import '../core/export/exporters.dart';
import '../core/l10n/app_strings.dart';
import '../core/notifications/notification_service.dart';
import '../core/security/biometric_gate.dart';
import '../core/storage/audio_store.dart';
import '../core/storage/document_store.dart';
import '../data/health_repository.dart';
import '../data/models.dart';

final databaseProvider = Provider<Database>((ref) {
  throw StateError('Database is not ready.');
});

final repositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(databaseProvider));
});

final documentStoreProvider = Provider<DocumentStore>((ref) {
  return DocumentStore(ref.watch(databaseProvider));
});

final audioStoreProvider = Provider<AudioStore>((ref) {
  return AudioStore(ref.watch(databaseProvider));
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    ref.watch(repositoryProvider),
    documents: ref.watch(documentStoreProvider),
    audio: ref.watch(audioStoreProvider),
  );
});

final exporterProvider = Provider<ReportExporter>((ref) {
  return ReportExporter(ref.watch(repositoryProvider));
});

final notificationProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final biometricProvider = Provider<BiometricGate>((ref) => BiometricGate());

class EpochNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final epochProvider = NotifierProvider<EpochNotifier, int>(EpochNotifier.new);

class LocaleNotifier extends Notifier<String> {
  @override
  String build() => 'en';

  Future<void> load() async {
    final stored = await ref.read(repositoryProvider).setting('locale');
    if (stored == 'ur' || stored == 'en') {
      state = stored!;
    }
  }

  Future<void> setLocale(String code) async {
    state = code;
    await ref.read(repositoryProvider).setSetting('locale', code);
  }
}

final localeCodeProvider = NotifierProvider<LocaleNotifier, String>(LocaleNotifier.new);

final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(localeCodeProvider));
});

class SelectedMemberNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedMemberProvider = NotifierProvider<SelectedMemberNotifier, int?>(SelectedMemberNotifier.new);

class LockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> load() async {
    final enabled = await ref.read(repositoryProvider).setting('lock_enabled');
    state = enabled == '1';
  }

  void unlock() => state = false;
  void lock() => state = true;
}

final lockedProvider = NotifierProvider<LockNotifier, bool>(LockNotifier.new);

final membersProvider = FutureProvider<List<FamilyMember>>((ref) async {
  ref.watch(epochProvider);
  return ref.watch(repositoryProvider).members();
});

final dashboardProvider = FutureProvider.family<DashboardData?, int>((ref, memberId) async {
  ref.watch(epochProvider);
  return ref.watch(repositoryProvider).dashboard(memberId);
});

void refreshData(WidgetRef ref) {
  ref.read(epochProvider.notifier).bump();
}

Locale localeFromCode(String code) => Locale(code);
