import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../../core/security/key_manager.dart';
import '../../core/security/vault_crypto.dart';

/// Manages app-private encrypted document bytes with staged import & cleanup (ADR-003).
class EncryptedFileVault {
  EncryptedFileVault({required this._keyManager, this._baseDirectoryOverride});

  final KeyManager _keyManager;
  final Directory? _baseDirectoryOverride;
  static const _uuid = Uuid();

  Future<Directory> _baseDir() async {
    if (_baseDirectoryOverride != null) return _baseDirectoryOverride;
    return getApplicationSupportDirectory();
  }

  Future<Directory> _vaultDir() async {
    final dir = Directory(p.join((await _baseDir()).path, 'vault'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _stagingDir() async {
    final dir = Directory(p.join((await _baseDir()).path, 'staging'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _blobFile(String blobId) async {
    final dir = await _vaultDir();
    // Strict basename sanitization prevents path traversal.
    final safeId = p.basenameWithoutExtension(blobId);
    return File(p.join(dir.path, '$safeId.lvf'));
  }

  /// Validates, encrypts via staging, verifies round-trip integrity, and atomically moves into vault.
  /// Returns the generated `blobId`.
  Future<String> storeEncrypted({
    required String documentId,
    required Uint8List plaintextBytes,
  }) async {
    if (plaintextBytes.isEmpty) {
      throw const AppFailure(
        code: FailureCode.unsupportedFile,
        message: 'The selected file is empty.',
      );
    }
    if (plaintextBytes.length > AppConfig.maxDocumentBytes) {
      throw const AppFailure(
        code: FailureCode.fileTooLarge,
        message: 'File exceeds the 15 MB limit.',
        recoveryHint: 'Compress or select a smaller PDF or image.',
      );
    }

    final blobId = _uuid.v4();
    final key = await _keyManager.getOrCreateVaultKey();
    final stagingDir = await _stagingDir();
    final stagingFile = File(p.join(stagingDir.path, '$blobId.tmp'));

    try {
      final encrypted = await VaultCrypto.encryptBytes(
        plaintext: plaintextBytes,
        keyBytes: key,
        documentId: documentId,
      );
      await stagingFile.writeAsBytes(encrypted, flush: true);

      // Verify encrypted blob integrity before committing into vault.
      final verifyBytes = await stagingFile.readAsBytes();
      await VaultCrypto.decryptBytes(
        encrypted: verifyBytes,
        keyBytes: key,
        documentId: documentId,
      );

      final destFile = await _blobFile(blobId);
      await stagingFile.rename(destFile.path);
      return blobId;
    } on FileSystemException catch (e) {
      await _safeDelete(stagingFile);
      throw AppFailure(
        code: FailureCode.storageFull,
        message:
            'Unable to save encrypted file (${e.osError?.message ?? 'storage error'}).',
        recoveryHint: 'Free up device storage and try again.',
      );
    } catch (e) {
      await _safeDelete(stagingFile);
      if (e is AppFailure) rethrow;
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message: 'Failed to encrypt and store the document.',
      );
    }
  }

  /// Reads and decrypts a stored document blob into memory.
  Future<Uint8List> readDecrypted({
    required String documentId,
    required String blobId,
  }) async {
    final file = await _blobFile(blobId);
    if (!await file.exists()) {
      throw const AppFailure(
        code: FailureCode.notFound,
        message: 'Encrypted document file is missing from local storage.',
      );
    }
    final key = await _keyManager.getOrCreateVaultKey();
    final encrypted = await file.readAsBytes();
    return VaultCrypto.decryptBytes(
      encrypted: encrypted,
      keyBytes: key,
      documentId: documentId,
    );
  }

  /// Writes decrypted bytes to a temporary cache file for explicit OS share/export.
  Future<File> writeTemporaryExportFile({
    required String documentId,
    required String blobId,
    required String suggestedFileName,
  }) async {
    final bytes = await readDecrypted(documentId: documentId, blobId: blobId);
    final tempDir = _baseDirectoryOverride != null
        ? Directory(p.join(_baseDirectoryOverride.path, 'temp_export'))
        : await getTemporaryDirectory();
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    final safeName = suggestedFileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    final outFile = File(p.join(tempDir.path, 'lv_export_$safeName'));
    await outFile.writeAsBytes(bytes, flush: true);
    return outFile;
  }

  Future<void> deleteBlob(String blobId) async {
    final file = await _blobFile(blobId);
    await _safeDelete(file);
  }

  Future<int> getTotalVaultBytes() async {
    final dir = await _vaultDir();
    var total = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Removes orphaned staging and temporary decrypted export files.
  Future<void> cleanupStaging() async {
    final dir = await _stagingDir();
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        await _safeDelete(entity);
      }
    }
    final tempExportDir = _baseDirectoryOverride != null
        ? Directory(p.join(_baseDirectoryOverride.path, 'temp_export'))
        : Directory(p.join((await getTemporaryDirectory()).path));
    if (await tempExportDir.exists()) {
      await for (final entity in tempExportDir.list(followLinks: false)) {
        if (entity is File && entity.path.contains('lv_export_')) {
          await _safeDelete(entity);
        }
      }
    }
  }

  /// Removes all encrypted vault blobs and staging files (Delete All Local Data).
  Future<void> deleteAllFiles() async {
    final vault = await _vaultDir();
    if (await vault.exists()) {
      await vault.delete(recursive: true);
    }
    final staging = await _stagingDir();
    if (await staging.exists()) {
      await staging.delete(recursive: true);
    }
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup; never hide original error.
    }
  }
}
