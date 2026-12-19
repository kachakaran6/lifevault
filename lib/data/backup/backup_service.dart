import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../repositories/lifevault_repository.dart';

/// Preview summary returned after authenticating & validating a backup archive.
class BackupPreview {
  const BackupPreview({
    required this.formatVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.recordCounts,
    required this.attachmentCount,
    required this.decodedPayload,
  });

  final int formatVersion;
  final int schemaVersion;
  final String createdAt;
  final Map<String, int> recordCounts;
  final int attachmentCount;
  final Map<String, Object?> decodedPayload;

  int get totalRecords => recordCounts.values.fold(0, (a, b) => a + b);
}

/// Encrypted versioned backup/restore service (`LVBK` v1, ADR-006).
/// Passphrase is NEVER stored anywhere.
class BackupService {
  BackupService({required this.repository});

  final LifeVaultRepository repository;
  static const int _kdfIterations = 120000;
  static const int _magicLen = 4;
  static const int _versionLen = 1;
  static const int _headerLenBytes = 4;
  static const int _macLen = 16;

  static final AesGcm _aesGcm = AesGcm.with256bits();
  static final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _kdfIterations,
    bits: 256,
  );
  static final List<String> _backupTables = [
    'person_profiles',
    'doctors',
    'hospitals',
    'emergency_contacts',
    'documents',
    'medical_conditions',
    'allergies',
    'medications',
    'medical_events',
    'insurance_policies',
    'profile_contact_links',
    'profile_doctor_links',
  ];

  /// Creates an encrypted `.lvbackup` archive containing all DB records & decrypted attachments.
  Future<Uint8List> createEncryptedBackup(String passphrase) async {
    if (passphrase.trim().length < 6) {
      throw const AppFailure(
        code: FailureCode.validation,
        message: 'Backup passphrase must be at least 6 characters.',
      );
    }

    final db = repository.database.raw;
    final tablesData = <String, List<Map<String, Object?>>>{};
    final recordCounts = <String, int>{};

    for (final table in _backupTables) {
      final rows = await db.query(table);
      tablesData[table] = rows;
      recordCounts[table] = rows.length;
    }

    final docRows = tablesData['documents'] ?? [];
    final attachments = <String, Map<String, String>>{};
    for (final doc in docRows) {
      final docId = doc['id']! as String;
      final blobId = doc['blob_id']! as String;
      final plainBytes = await repository.fileVault.readDecrypted(
        documentId: docId,
        blobId: blobId,
      );
      final digest = hash.sha256.convert(plainBytes).toString();
      attachments[docId] = {
        'sha256': digest,
        'dataB64': base64Encode(plainBytes),
      };
    }

    final payloadJson = utf8.encode(
      jsonEncode({'tables': tablesData, 'attachments': attachments}),
    );

    final rng = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(32, (_) => rng.nextInt(256)),
    );
    final nonce = Uint8List.fromList(_aesGcm.newNonce());
    final createdAt = DateTime.now().toUtc().toIso8601String();

    final headerMap = <String, Object?>{
      'formatVersion': AppConfig.backupFormatVersion,
      'schemaVersion': AppConfig.databaseSchemaVersion,
      'createdAt': createdAt,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': _kdfIterations,
      'saltB64': base64Encode(salt),
      'nonceB64': base64Encode(nonce),
      'recordCounts': recordCounts,
      'attachmentCount': attachments.length,
    };
    final headerBytes = utf8.encode(jsonEncode(headerMap));

    final key = await _deriveKey(passphrase, salt, _kdfIterations);
    final secretBox = await _aesGcm.encrypt(
      payloadJson,
      secretKey: key,
      nonce: nonce,
      aad: headerBytes,
    );

    final lenData = ByteData(_headerLenBytes)
      ..setUint32(0, headerBytes.length, Endian.big);

    final out = BytesBuilder(copy: false)
      ..add(utf8.encode(AppConfig.backupMagic))
      ..addByte(AppConfig.backupFormatVersion)
      ..add(lenData.buffer.asUint8List())
      ..add(headerBytes)
      ..add(secretBox.cipherText)
      ..add(secretBox.mac.bytes);

    return out.toBytes();
  }

  /// Completely validates and decrypts a backup archive in isolation without touching DB/vault.
  Future<BackupPreview> validateAndDecryptBackup({
    required Uint8List archiveBytes,
    required String passphrase,
  }) async {
    if (archiveBytes.length > AppConfig.maxBackupBytes) {
      throw const AppFailure(
        code: FailureCode.fileTooLarge,
        message: 'Backup archive exceeds the maximum supported size.',
      );
    }
    const minPrefix = _magicLen + _versionLen + _headerLenBytes;
    if (archiveBytes.length < minPrefix + _macLen) {
      throw const AppFailure(
        code: FailureCode.corruptBackup,
        message: 'Backup file is truncated or corrupted.',
      );
    }

    final magic = utf8.decode(
      archiveBytes.sublist(0, _magicLen),
      allowMalformed: true,
    );
    if (magic != AppConfig.backupMagic) {
      throw const AppFailure(
        code: FailureCode.corruptBackup,
        message: 'This file is not a valid LifeVault backup.',
      );
    }

    final version = archiveBytes[_magicLen];
    if (version != AppConfig.backupFormatVersion) {
      throw const AppFailure(
        code: FailureCode.incompatibleVersion,
        message: 'Backup format version is not supported by this app version.',
      );
    }

    final headerLen = ByteData.sublistView(
      archiveBytes,
      _magicLen + _versionLen,
      minPrefix,
    ).getUint32(0, Endian.big);
    if (headerLen <= 0 ||
        minPrefix + headerLen + _macLen > archiveBytes.length) {
      throw const AppFailure(
        code: FailureCode.corruptBackup,
        message: 'Backup header is corrupted.',
      );
    }

    final headerBytes = archiveBytes.sublist(minPrefix, minPrefix + headerLen);
    final Map<String, Object?> header;
    try {
      header = jsonDecode(utf8.decode(headerBytes)) as Map<String, Object?>;
    } catch (_) {
      throw const AppFailure(
        code: FailureCode.corruptBackup,
        message: 'Backup metadata could not be parsed.',
      );
    }

    final schemaVersion = (header['schemaVersion'] as int?) ?? 0;
    if (schemaVersion > AppConfig.databaseSchemaVersion || schemaVersion < 1) {
      throw const AppFailure(
        code: FailureCode.incompatibleVersion,
        message: 'Backup was created with an incompatible database schema.',
      );
    }

    final salt = base64Decode(header['saltB64']! as String);
    final nonce = base64Decode(header['nonceB64']! as String);
    final iterations = (header['iterations'] as int?) ?? _kdfIterations;
    final macStart = archiveBytes.length - _macLen;
    final cipherText = archiveBytes.sublist(minPrefix + headerLen, macStart);
    final macBytes = archiveBytes.sublist(macStart);

    final key = await _deriveKey(
      passphrase,
      Uint8List.fromList(salt),
      iterations,
    );
    final List<int> plainBytes;
    try {
      plainBytes = await _aesGcm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
        secretKey: key,
        aad: headerBytes,
      );
    } on SecretBoxAuthenticationError {
      throw const AppFailure(
        code: FailureCode.wrongPassphrase,
        message: 'Incorrect passphrase or tampered backup file.',
        recoveryHint:
            'Double-check your passphrase and verify the backup file.',
      );
    }

    final Map<String, Object?> payload;
    try {
      payload = jsonDecode(utf8.decode(plainBytes)) as Map<String, Object?>;
    } catch (_) {
      throw const AppFailure(
        code: FailureCode.corruptBackup,
        message: 'Backup payload could not be decoded.',
      );
    }

    // Verify SHA-256 hash of every embedded attachment before allowing restore.
    final attachments =
        (payload['attachments'] as Map<String, Object?>?) ?? const {};
    for (final entry in attachments.entries) {
      final info = entry.value as Map<String, Object?>;
      final expectedHash = info['sha256'] as String;
      final bytes = base64Decode(info['dataB64'] as String);
      final actualHash = hash.sha256.convert(bytes).toString();
      if (actualHash != expectedHash) {
        throw const AppFailure(
          code: FailureCode.corruptBackup,
          message:
              'An attachment inside the backup failed integrity verification.',
        );
      }
    }

    final rawCounts = (header['recordCounts'] as Map<String, Object?>?) ?? {};
    final counts = rawCounts.map((k, v) => MapEntry(k, (v as num).toInt()));

    return BackupPreview(
      formatVersion: version,
      schemaVersion: schemaVersion,
      createdAt: (header['createdAt'] as String?) ?? '',
      recordCounts: counts,
      attachmentCount:
          (header['attachmentCount'] as int?) ?? attachments.length,
      decodedPayload: payload,
    );
  }

  /// Applies a previously validated backup in Replace or Merge mode.
  Future<void> applyValidatedRestore({
    required BackupPreview preview,
    required bool replaceExisting,
  }) async {
    final tables =
        (preview.decodedPayload['tables'] as Map<String, Object?>?) ?? {};
    final attachments =
        (preview.decodedPayload['attachments'] as Map<String, Object?>?) ?? {};

    // First stage and encrypt all attachment blobs under fresh blobIds so failure never corrupts DB.
    final newBlobIds = <String, String>{};
    try {
      for (final entry in attachments.entries) {
        final docId = entry.key;
        final info = entry.value as Map<String, Object?>;
        final bytes = Uint8List.fromList(
          base64Decode(info['dataB64'] as String),
        );
        final blobId = await repository.fileVault.storeEncrypted(
          documentId: docId,
          plaintextBytes: bytes,
        );
        newBlobIds[docId] = blobId;
      }

      await repository.database.transaction((txn) async {
        if (replaceExisting) {
          for (final table in _backupTables.reversed) {
            await txn.delete(table);
          }
        }

        for (final table in _backupTables) {
          final rows = (tables[table] as List<Object?>?) ?? const [];
          for (final raw in rows) {
            final row = Map<String, Object?>.from(raw! as Map);
            if (table == 'documents') {
              final docId = row['id']! as String;
              if (newBlobIds.containsKey(docId)) {
                row['blob_id'] = newBlobIds[docId];
              }
            }
            await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });
    } catch (e) {
      // Clean up newly staged blobs if DB transaction failed.
      for (final blobId in newBlobIds.values) {
        await repository.fileVault.deleteBlob(blobId);
      }
      rethrow;
    }
  }

  Future<SecretKey> _deriveKey(
    String passphrase,
    Uint8List salt,
    int iterations,
  ) async {
    final kdf = iterations == _kdfIterations
        ? _pbkdf2
        : Pbkdf2(
            macAlgorithm: Hmac.sha256(),
            iterations: iterations,
            bits: 256,
          );
    return kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
  }
}
