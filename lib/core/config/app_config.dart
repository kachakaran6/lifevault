/// Application-wide constants and safety limits for LifeVault MVP.
abstract final class AppConfig {
  static const String appName = 'LifeVault';
  static const String tagline = 'Your health information, organised and ready.';

  /// Exact Android application ID required by PRD.md and CONSTRAINTS.md.
  static const String applicationId = 'com.samyukt.lifefvault';

  /// Current encrypted SQLite schema version.
  static const int databaseSchemaVersion = 1;
  static const String databaseFileName = 'lifevault.db';

  /// Encrypted backup container format version (independent of DB schema).
  static const int backupFormatVersion = 1;
  static const String backupFileExtension = 'lvbackup';
  static const String backupMagic = 'LVBK';

  /// Encrypted document vault container format version.
  static const String vaultMagic = 'LVF1';
  static const int vaultFormatVersion = 1;

  /// Maximum allowed document size per imported file (15 MB).
  static const int maxDocumentBytes = 15 * 1024 * 1024;

  /// Maximum allowed backup archive size for restore validation (150 MB).
  static const int maxBackupBytes = 150 * 1024 * 1024;

  /// Minimum free space buffer required before importing a file (5 MB).
  static const int minFreeSpaceBufferBytes = 5 * 1024 * 1024;

  /// Supported document extensions (lowercase, without dot).
  static const Set<String> supportedDocumentExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
  };

  /// MethodChannel for Android window security (`FLAG_SECURE`).
  static const String securityChannelName = 'com.samyukt.lifefvault/security';

  /// Maximum PIN failed attempts before progressive lockout begins.
  static const int maxPinAttemptsBeforeLockout = 5;

  /// Progressive lockout durations in seconds after repeated PIN failures.
  static const List<int> pinLockoutSeconds = [30, 120, 300, 900];

  /// Standard medical disclaimer shown in Emergency Mode and Settings.
  static const String medicalDisclaimer =
      'Information entered by you. LifeVault does not diagnose, recommend '
      'treatment, or clinically verify medical records. Confirm details with '
      'the patient, caregiver, or clinician where possible. In an emergency, '
      'contact local emergency services and seek professional medical care.';
}
