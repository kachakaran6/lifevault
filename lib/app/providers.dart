import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ecosystem/play_ecosystem_service.dart';
import '../core/ecosystem/samyukt_registry_service.dart';
import '../core/security/key_manager.dart';
import '../data/backup/backup_service.dart';
import '../data/database/local_database.dart';
import '../data/file_vault/encrypted_file_vault.dart';
import '../data/repositories/lifevault_repository.dart';
import '../domain/entities/entities.dart';

/// Core singletons initialized in `main()` and overridden via `ProviderScope`.
final keyManagerProvider = Provider<KeyManager>((ref) => KeyManager());

final localDatabaseProvider = Provider<LocalDatabase>(
  (ref) => throw UnimplementedError('Must override localDatabaseProvider'),
);

final encryptedFileVaultProvider = Provider<EncryptedFileVault>(
  (ref) => EncryptedFileVault(keyManager: ref.watch(keyManagerProvider)),
);

final repositoryProvider = Provider<LifeVaultRepository>(
  (ref) => LifeVaultRepository(
    database: ref.watch(localDatabaseProvider),
    fileVault: ref.watch(encryptedFileVaultProvider),
  ),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(repository: ref.watch(repositoryProvider)),
);

/// Simple revision counter bumped after mutations so dependent providers refresh.
class DataRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final dataRevisionProvider = NotifierProvider<DataRevisionNotifier, int>(
  DataRevisionNotifier.new,
);

/// App Settings (persisted in encrypted SQLite).
class AppSettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    ref.watch(dataRevisionProvider);
    return ref.watch(repositoryProvider).getSettings();
  }

  Future<void> updateSettings(AppSettings next) async {
    final repo = ref.read(repositoryProvider);
    await repo.updateSettings(next);
    state = AsyncData(next);
    ref.read(dataRevisionProvider.notifier).bump();
  }
}

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsNotifier, AppSettings>(
      AppSettingsNotifier.new,
    );

/// Tracks whether the current session is locked (when app lock is enabled).
class SessionLockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void lock() => state = true;
  void unlock() => state = false;
}

final sessionLockedProvider = NotifierProvider<SessionLockNotifier, bool>(
  SessionLockNotifier.new,
);

/// Profiles list.
final profilesProvider = FutureProvider<List<PersonProfile>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getProfiles();
});

final archivedProfilesProvider = FutureProvider<List<PersonProfile>>((
  ref,
) async {
  ref.watch(dataRevisionProvider);
  final all = await ref
      .watch(repositoryProvider)
      .getProfiles(includeArchived: true);
  return all.where((p) => p.archived).toList();
});

final profileDetailProvider = FutureProvider.family<PersonProfile?, String>((
  ref,
  id,
) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getProfileById(id);
});

final conditionsProvider =
    FutureProvider.family<List<MedicalCondition>, String>((ref, personId) {
      ref.watch(dataRevisionProvider);
      return ref.watch(repositoryProvider).getConditions(personId);
    });

final allergiesProvider = FutureProvider.family<List<Allergy>, String>((
  ref,
  personId,
) {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getAllergies(personId);
});

final medicationsProvider = FutureProvider.family<List<Medication>, String>((
  ref,
  personId,
) {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getMedications(personId);
});

final medicalEventsProvider = FutureProvider.family<List<MedicalEvent>, String>(
  (ref, personId) {
    ref.watch(dataRevisionProvider);
    return ref.watch(repositoryProvider).getMedicalEvents(personId);
  },
);

final documentsProvider = FutureProvider<List<VaultDocument>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getDocuments();
});

final profileDocumentsProvider =
    FutureProvider.family<List<VaultDocument>, String>((ref, personId) {
      ref.watch(dataRevisionProvider);
      return ref.watch(repositoryProvider).getDocuments(personId: personId);
    });

final contactsProvider = FutureProvider<List<EmergencyContact>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getAllContacts();
});

final profileContactsProvider =
    FutureProvider.family<List<EmergencyContact>, String>((ref, personId) {
      ref.watch(dataRevisionProvider);
      return ref.watch(repositoryProvider).getContactsForProfile(personId);
    });

final doctorsProvider = FutureProvider<List<Doctor>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getAllDoctors();
});

final profileDoctorsProvider = FutureProvider.family<List<Doctor>, String>((
  ref,
  personId,
) {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getDoctorsForProfile(personId);
});

final hospitalsProvider = FutureProvider<List<Hospital>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getHospitals();
});

final insuranceProvider = FutureProvider<List<InsurancePolicy>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).getInsurancePolicies();
});

final profileInsuranceProvider =
    FutureProvider.family<List<InsurancePolicy>, String>((ref, personId) {
      ref.watch(dataRevisionProvider);
      return ref
          .watch(repositoryProvider)
          .getInsurancePolicies(personId: personId);
    });

final emergencySummaryProvider =
    FutureProvider.family<EmergencySummary, String>((ref, personId) {
      ref.watch(dataRevisionProvider);
      return ref.watch(repositoryProvider).getEmergencySummary(personId);
    });

final vaultStorageBytesProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(encryptedFileVaultProvider).getTotalVaultBytes();
});

/// Derived Getting-Started checklist state (no new DB tables).
/// PIN lock is optional and not required to complete the checklist.
class GettingStartedStatus {
  const GettingStartedStatus({
    required this.dismissed,
    required this.hasProfile,
    required this.hasContact,
    required this.hasMedicalDetails,
    required this.hasHospital,
    required this.hasBackup,
  });

  final bool dismissed;
  final bool hasProfile;
  final bool hasContact;
  final bool hasMedicalDetails;
  final bool hasHospital;
  final bool hasBackup;

  int get doneCount => [
    hasProfile,
    hasContact,
    hasMedicalDetails,
    hasHospital,
    hasBackup,
  ].where((x) => x).length;

  bool get allDone => doneCount == 5;
}

final gettingStartedProvider = FutureProvider<GettingStartedStatus>((
  ref,
) async {
  ref.watch(dataRevisionProvider);
  final settings = ref.watch(appSettingsProvider).value;
  final repo = ref.watch(repositoryProvider);
  final keyManager = ref.watch(keyManagerProvider);
  final dismissed = await keyManager.isChecklistDismissed();
  final profiles = await repo.getProfiles();
  final contacts = await repo.getAllContacts();
  final hospitals = await repo.getHospitals();
  final resolvedSettings = settings ?? await repo.getSettings();

  var hasMedical = false;
  for (final p in profiles) {
    final allergies = await repo.getAllergies(p.id);
    final conditions = await repo.getConditions(p.id);
    final meds = await repo.getMedications(p.id);
    if (allergies.isNotEmpty ||
        conditions.isNotEmpty ||
        meds.isNotEmpty ||
        p.allergyStatus == AllergyStatus.confirmedNone) {
      hasMedical = true;
      break;
    }
  }

  return GettingStartedStatus(
    dismissed: dismissed,
    hasProfile: profiles.isNotEmpty,
    hasContact: contacts.isNotEmpty,
    hasMedicalDetails: hasMedical,
    hasHospital: hospitals.isNotEmpty,
    hasBackup: resolvedSettings.lastBackupAt != null,
  );
});

final playEcosystemProvider = Provider<PlayEcosystemService>(
  (ref) => PlayEcosystemService(),
);

final samyuktRegistryProvider = Provider<SamyuktRegistryService>(
  (ref) => SamyuktRegistryService(),
);

final packageMetadataProvider = FutureProvider<PackageMetadata>((ref) {
  return ref.watch(playEcosystemProvider).getPackageMetadata();
});

final ourAppsProvider = FutureProvider<SamyuktRegistryResult>((ref) {
  return ref.watch(samyuktRegistryProvider).fetchApps();
});
