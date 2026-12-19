import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../config/app_config.dart';
import '../errors/app_failure.dart';

/// Authenticated AES-256-GCM encryption for document vault blobs (ADR-003).
/// Container layout: [magic "LVF1": 4][version: 1][nonce: 12][ciphertext][mac: 16]
abstract final class VaultCrypto {
  static final AesGcm _aesGcm = AesGcm.with256bits();
  static const int _magicLen = 4;
  static const int _versionLen = 1;
  static const int _nonceLen = 12;
  static const int _macLen = 16;
  static const int headerLen = _magicLen + _versionLen + _nonceLen;

  static Future<Uint8List> encryptBytes({
    required Uint8List plaintext,
    required Uint8List keyBytes,
    required String documentId,
  }) async {
    if (keyBytes.length != 32) {
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message: 'Invalid encryption key length.',
      );
    }

    final secretKey = SecretKey(keyBytes);
    final nonce = _aesGcm.newNonce();
    final aad = utf8.encode(
      '${AppConfig.vaultMagic}:v${AppConfig.vaultFormatVersion}:$documentId',
    );

    final secretBox = await _aesGcm.encrypt(
      plaintext,
      secretKey: secretKey,
      nonce: nonce,
      aad: aad,
    );

    final out = BytesBuilder(copy: false)
      ..add(utf8.encode(AppConfig.vaultMagic))
      ..addByte(AppConfig.vaultFormatVersion)
      ..add(secretBox.nonce)
      ..add(secretBox.cipherText)
      ..add(secretBox.mac.bytes);

    return out.toBytes();
  }

  static Future<Uint8List> decryptBytes({
    required Uint8List encrypted,
    required Uint8List keyBytes,
    required String documentId,
  }) async {
    if (keyBytes.length != 32) {
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message: 'Invalid decryption key length.',
      );
    }
    if (encrypted.length < headerLen + _macLen) {
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message: 'Encrypted file is incomplete or corrupted.',
      );
    }

    final magic = utf8.decode(
      encrypted.sublist(0, _magicLen),
      allowMalformed: true,
    );
    if (magic != AppConfig.vaultMagic) {
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message: 'Unrecognised encrypted file format.',
      );
    }

    final version = encrypted[_magicLen];
    if (version != AppConfig.vaultFormatVersion) {
      throw const AppFailure(
        code: FailureCode.incompatibleVersion,
        message: 'Unsupported encrypted file version.',
      );
    }

    final nonceStart = _magicLen + _versionLen;
    final nonce = encrypted.sublist(nonceStart, nonceStart + _nonceLen);
    final macStart = encrypted.length - _macLen;
    final cipherText = encrypted.sublist(nonceStart + _nonceLen, macStart);
    final macBytes = encrypted.sublist(macStart);

    final aad = utf8.encode('${AppConfig.vaultMagic}:v$version:$documentId');

    try {
      final clear = await _aesGcm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
        secretKey: SecretKey(keyBytes),
        aad: aad,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const AppFailure(
        code: FailureCode.encryptionError,
        message:
            'File integrity check failed. The file may be corrupted or tampered with.',
      );
    }
  }
}
