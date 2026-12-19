import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/errors/app_failure.dart';
import 'package:lifevault/core/security/key_manager.dart';
import 'package:lifevault/core/security/vault_crypto.dart';
import 'package:lifevault/core/utils/formatters.dart';

void main() {
  group('AppFormatters', () {
    test('masks sensitive identifiers safely', () {
      expect(AppFormatters.maskSensitiveNumber('POL-12345678'), '••••••••5678');
      expect(AppFormatters.maskSensitiveNumber('1234'), '••••');
      expect(AppFormatters.maskSensitiveNumber(null), 'Not provided');
      expect(AppFormatters.maskSensitiveNumber('   '), 'Not provided');
    });

    test('validates and sanitizes international phone numbers', () {
      expect(AppFormatters.isValidPhone('+91 98765 43210'), isTrue);
      expect(AppFormatters.isValidPhone('022-24123456'), isTrue);
      expect(AppFormatters.isValidPhone('12345'), isFalse);
      expect(
        AppFormatters.sanitizePhoneForUri('+91 98765-43210'),
        '+919876543210',
      );
    });

    test('calculates age accurately without guessing future dates', () {
      final ref = DateTime(2026, 12, 19);
      expect(
        AppFormatters.calculateAgeYears(DateTime(1996, 12, 19), now: ref),
        30,
      );
      expect(
        AppFormatters.calculateAgeYears(DateTime(1996, 12, 20), now: ref),
        29,
      );
      expect(
        AppFormatters.calculateAgeYears(DateTime(2030, 1, 1), now: ref),
        isNull,
      );
    });

    test('maps supported document extensions to MIME types', () {
      expect(AppFormatters.fileExtension('report.PDF'), 'pdf');
      expect(AppFormatters.mimeTypeForExtension('pdf'), 'application/pdf');
      expect(AppFormatters.mimeTypeForExtension('jpg'), 'image/jpeg');
      expect(AppFormatters.mimeTypeForExtension('jpeg'), 'image/jpeg');
      expect(AppFormatters.mimeTypeForExtension('png'), 'image/png');
      expect(AppFormatters.mimeTypeForExtension('exe'), isNull);
    });

    test('formats byte sizes readably', () {
      expect(AppFormatters.formatBytes(512), '512 B');
      expect(AppFormatters.formatBytes(2048), '2.0 KB');
      expect(AppFormatters.formatBytes(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('VaultCrypto AES-256-GCM', () {
    final key = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final wrongKey = Uint8List.fromList(List<int>.generate(32, (i) => i + 2));
    final plaintext = Uint8List.fromList(
      utf8.encode('Sample medical PDF bytes'),
    );

    test(
      'encrypts and decrypts round-trip with valid key and documentId',
      () async {
        final encrypted = await VaultCrypto.encryptBytes(
          plaintext: plaintext,
          keyBytes: key,
          documentId: 'doc-123',
        );
        expect(encrypted, isNot(equals(plaintext)));
        expect(utf8.decode(encrypted.sublist(0, 4)), 'LVF1');

        final decrypted = await VaultCrypto.decryptBytes(
          encrypted: encrypted,
          keyBytes: key,
          documentId: 'doc-123',
        );
        expect(decrypted, equals(plaintext));
      },
    );

    test('rejects wrong decryption key', () async {
      final encrypted = await VaultCrypto.encryptBytes(
        plaintext: plaintext,
        keyBytes: key,
        documentId: 'doc-123',
      );
      expect(
        () => VaultCrypto.decryptBytes(
          encrypted: encrypted,
          keyBytes: wrongKey,
          documentId: 'doc-123',
        ),
        throwsA(isA<AppFailure>()),
      );
    });

    test('rejects wrong documentId (AAD binding)', () async {
      final encrypted = await VaultCrypto.encryptBytes(
        plaintext: plaintext,
        keyBytes: key,
        documentId: 'doc-123',
      );
      expect(
        () => VaultCrypto.decryptBytes(
          encrypted: encrypted,
          keyBytes: key,
          documentId: 'doc-999',
        ),
        throwsA(isA<AppFailure>()),
      );
    });

    test('rejects tampered ciphertext', () async {
      final encrypted = await VaultCrypto.encryptBytes(
        plaintext: plaintext,
        keyBytes: key,
        documentId: 'doc-123',
      );
      final tampered = Uint8List.fromList(encrypted);
      tampered[tampered.length - 5] ^= 0xFF;
      expect(
        () => VaultCrypto.decryptBytes(
          encrypted: tampered,
          keyBytes: key,
          documentId: 'doc-123',
        ),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('KeyManager PIN hashing helpers', () {
    test(
      'derives deterministic salted PBKDF2 hash and compares constant-time',
      () async {
        final salt = Uint8List.fromList(List<int>.generate(16, (i) => i));
        final h1 = await KeyManager.derivePinHash('2468', salt);
        final h2 = await KeyManager.derivePinHash('2468', salt);
        final h3 = await KeyManager.derivePinHash('1357', salt);

        expect(KeyManager.constantTimeEquals(h1, h2), isTrue);
        expect(KeyManager.constantTimeEquals(h1, h3), isFalse);
      },
    );
  });
}
