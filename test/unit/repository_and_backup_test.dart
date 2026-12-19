import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/errors/app_failure.dart';
import 'package:lifevault/core/security/key_manager.dart';
import 'package:lifevault/data/backup/backup_service.dart';
import 'package:lifevault/data/database/local_database.dart';
import 'package:lifevault/data/file_vault/encrypted_file_vault.dart';
import 'package:lifevault/data/repositories/lifevault_repository.dart';
import 'package:lifevault/domain/entities/entities.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeKeyManager extends KeyManager {
  final Uint8List _vaultKey = Uint8List.fromList(
    List<int>.generate(32, (i) => (i * 7) % 256),
  );

  @override
  Future<Uint8List> getOrCreateVaultKey() async => _vaultKey;
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tempDir;
  late Database rawDb;
  late LocalDatabase localDb;
  late EncryptedFileVault vault;
  late LifeVaultRepository repo;
  late BackupService backupService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lifevault_test_');
    rawDb = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => LocalDatabase.runMigrations(db, 0, version),
      ),
    );
    localDb = LocalDatabase.fromOpenDatabase(rawDb);
    vault = EncryptedFileVault(
      keyManager: _FakeKeyManager(),
      baseDirectoryOverride: tempDir,
    );
    repo = LifeVaultRepository(database: localDb, fileVault: vault);
    backupService = BackupService(repository: repo);
  });

  tearDown(() async {
    await localDb.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'explicit allergy confirmation semantics and EmergencySummary projection',
    () async {
      final profile = await repo.createProfile(
        name: 'Asha Patel',
        bloodGroup: 'O+',
        bloodGroupConfirmed: true,
      );
      // Default must be unknown, NEVER confirmedNone
      expect(profile.allergyStatus, AllergyStatus.unknown);

      await repo.confirmNoKnownAllergies(profile.id);
      var reloaded = await repo.getProfileById(profile.id);
      expect(reloaded!.allergyStatus, AllergyStatus.confirmedNone);

      // Adding an allergy flips status to hasAllergies
      final now = DateTime.now().toUtc().toIso8601String();
      await repo.saveAllergy(
        Allergy(
          id: 'alg-1',
          personId: profile.id,
          substance: 'Penicillin',
          reaction: 'Rash',
          severity: AllergySeverity.severe,
          confirmed: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      reloaded = await repo.getProfileById(profile.id);
      expect(reloaded!.allergyStatus, AllergyStatus.hasAllergies);

      // Cannot confirm no known allergies while allergies exist
      expect(
        () => repo.confirmNoKnownAllergies(profile.id),
        throwsA(isA<AppFailure>()),
      );

      final summary = await repo.getEmergencySummary(profile.id);
      expect(summary.profile.name, 'Asha Patel');
      expect(summary.allergies.length, 1);
      expect(summary.allergies.first.substance, 'Penicillin');
    },
  );

  test(
    'offline search finds people, docs, doctors, hospitals, and contacts',
    () async {
      final p = await repo.createProfile(name: 'Rohan Mehta', bloodGroup: 'B+');
      await repo.importDocument(
        personId: p.id,
        title: 'Cardiology ECG Report',
        category: DocumentCategory.reports,
        fileBytes: Uint8List.fromList(utf8.encode('fake-pdf-content')),
        mimeType: 'application/pdf',
        fileExtension: 'pdf',
      );
      final now = DateTime.now().toUtc().toIso8601String();
      await repo.saveDoctor(
        Doctor(
          id: 'doc-1',
          name: 'Dr. Kavita Shah',
          specialty: 'Cardiology',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.saveHospital(
        Hospital(
          id: 'hos-1',
          name: 'City Care Hospital',
          area: 'Navrangpura',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.saveContact(
        EmergencyContact(
          id: 'con-1',
          name: 'Meera Mehta',
          phone: '+919876543210',
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect((await repo.searchAll('Rohan')).length, 1);
      expect((await repo.searchAll('Cardiology')).length, 2); // doc + doctor
      expect((await repo.searchAll('Navrangpura')).length, 1);
      expect((await repo.searchAll('98765')).length, 1);
    },
  );

  test(
    'encrypted backup round-trip, wrong passphrase, corruption, and replace restore',
    () async {
      final p = await repo.createProfile(name: 'Vikram Nair', bloodGroup: 'A+');
      final fileBytes = Uint8List.fromList(
        utf8.encode('Confidential PDF bytes'),
      );
      final doc = await repo.importDocument(
        personId: p.id,
        title: 'Blood Test',
        category: DocumentCategory.reports,
        fileBytes: fileBytes,
        mimeType: 'application/pdf',
        fileExtension: 'pdf',
        documentDate: '2026-10-15',
      );

      final archive = await backupService.createEncryptedBackup(
        'StrongPass#123',
      );
      expect(utf8.decode(archive.sublist(0, 4)), 'LVBK');

      // Wrong passphrase rejected
      expect(
        () => backupService.validateAndDecryptBackup(
          archiveBytes: archive,
          passphrase: 'WrongPassword',
        ),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.code,
            'code',
            FailureCode.wrongPassphrase,
          ),
        ),
      );

      // Tampered archive rejected
      final tampered = Uint8List.fromList(archive);
      tampered[tampered.length - 3] ^= 0x55;
      expect(
        () => backupService.validateAndDecryptBackup(
          archiveBytes: tampered,
          passphrase: 'StrongPass#123',
        ),
        throwsA(isA<AppFailure>()),
      );

      // Wipe DB & vault, then restore
      await repo.clearAllDatabaseTables();
      expect(await repo.getProfiles(), isEmpty);

      final preview = await backupService.validateAndDecryptBackup(
        archiveBytes: archive,
        passphrase: 'StrongPass#123',
      );
      expect(preview.attachmentCount, 1);
      await backupService.applyValidatedRestore(
        preview: preview,
        replaceExisting: true,
      );

      final restoredProfiles = await repo.getProfiles();
      expect(restoredProfiles.length, 1);
      expect(restoredProfiles.first.name, 'Vikram Nair');

      final restoredDocs = await repo.getDocuments(personId: p.id);
      expect(restoredDocs.length, 1);
      expect(restoredDocs.first.documentDate, '2026-10-15');
      final decrypted = await vault.readDecrypted(
        documentId: doc.id,
        blobId: restoredDocs.first.blobId,
      );
      expect(decrypted, equals(fileBytes));
    },
  );

  test(
    'profile deletion impact counts linked records and cascades cleanly',
    () async {
      final p = await repo.createProfile(name: 'Delete Me');
      await repo.importDocument(
        personId: p.id,
        title: 'Scan',
        category: DocumentCategory.imaging,
        fileBytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/png',
        fileExtension: 'png',
      );
      final impact = await repo.getProfileDeletionImpact(p.id);
      expect(impact.documentsCount, 1);
      expect(impact.total, 1);

      await repo.deleteProfilePermanently(p.id);
      expect(await repo.getProfiles(), isEmpty);
      expect(await repo.getDocuments(), isEmpty);
    },
  );
}
