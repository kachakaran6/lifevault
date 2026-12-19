import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import '../errors/app_failure.dart';

/// Platform secure storage wrapper backed by Android Keystore (ADR-004).
/// Never logs keys, PINs, or hashes.
class KeyManager {
  KeyManager({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _storage;
  static const _securityChannel = MethodChannel(AppConfig.securityChannelName);

  static const _dbKeyName = 'lv_db_key_v1';
  static const _vaultKeyName = 'lv_vault_key_v1';
  static const _pinHashName = 'lv_pin_hash_v1';
  static const _pinSaltName = 'lv_pin_salt_v1';
  static const _pinAttemptsName = 'lv_pin_attempts_v1';
  static const _pinLockoutUntilName = 'lv_pin_lockout_until_v1';
  static const _checklistDismissedKey = 'lv_ui_checklist_dismissed_v1';
  static const _emergencyTipShownKey = 'lv_ui_emergency_tip_shown_v1';

  static const int _pinIterations = 100000;
  static final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _pinIterations,
    bits: 256,
  );

  final Random _rng = Random.secure();

  Uint8List _randomBytes(int length) {
    return Uint8List.fromList(
      List<int>.generate(length, (_) => _rng.nextInt(256)),
    );
  }

  /// Returns the base64-encoded 256-bit DB encryption key, creating one on first run.
  Future<String> getOrCreateDatabaseKey() async {
    try {
      final existing = await _storage.read(key: _dbKeyName);
      if (existing != null && existing.isNotEmpty) {
        return existing;
      }
      final keyBytes = _randomBytes(32);
      final encoded = base64Encode(keyBytes);
      await _storage.write(key: _dbKeyName, value: encoded);
      return encoded;
    } catch (_) {
      throw const AppFailure(
        code: FailureCode.keyUnavailable,
        message: 'Unable to access secure device key storage.',
        recoveryHint:
            'Ensure device lock screen storage is available and retry.',
      );
    }
  }

  /// Returns the 256-bit File Vault master key, creating one on first run.
  Future<Uint8List> getOrCreateVaultKey() async {
    try {
      final existing = await _storage.read(key: _vaultKeyName);
      if (existing != null && existing.isNotEmpty) {
        return Uint8List.fromList(base64Decode(existing));
      }
      final keyBytes = _randomBytes(32);
      await _storage.write(key: _vaultKeyName, value: base64Encode(keyBytes));
      return keyBytes;
    } catch (_) {
      throw const AppFailure(
        code: FailureCode.keyUnavailable,
        message: 'Unable to access document encryption key.',
        recoveryHint: 'Restart the app and ensure device storage is unlocked.',
      );
    }
  }

  Future<bool> hasPin() async {
    final hash = await _storage.read(key: _pinHashName);
    return hash != null && hash.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      throw const AppFailure(
        code: FailureCode.validation,
        message: 'PIN must be 4 to 6 digits.',
      );
    }
    final salt = _randomBytes(16);
    final hash = await derivePinHash(pin, salt);
    await _storage.write(key: _pinSaltName, value: base64Encode(salt));
    await _storage.write(key: _pinHashName, value: base64Encode(hash));
    await resetPinAttempts();
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinHashName);
    await _storage.delete(key: _pinSaltName);
    await resetPinAttempts();
  }

  /// Pure static helper used by both runtime and unit tests.
  static Future<Uint8List> derivePinHash(String pin, Uint8List salt) async {
    final secretKey = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    final bytes = await secretKey.extractBytes();
    return Uint8List.fromList(bytes);
  }

  /// Constant-time comparison to avoid timing side-channels.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<DateTime?> getLockoutUntil() async {
    final raw = await _storage.read(key: _pinLockoutUntilName);
    if (raw == null || raw.isEmpty) return null;
    final ms = int.tryParse(raw);
    if (ms == null) return null;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    return dt.isAfter(DateTime.now().toUtc()) ? dt : null;
  }

  Future<int> getFailedPinAttempts() async {
    final raw = await _storage.read(key: _pinAttemptsName);
    return int.tryParse(raw ?? '0') ?? 0;
  }

  Future<void> resetPinAttempts() async {
    await _storage.delete(key: _pinAttemptsName);
    await _storage.delete(key: _pinLockoutUntilName);
  }

  /// Verifies PIN with progressive lockout after [AppConfig.maxPinAttemptsBeforeLockout].
  Future<PinVerificationResult> verifyPin(String pin) async {
    final lockoutUntil = await getLockoutUntil();
    if (lockoutUntil != null) {
      return PinVerificationResult.lockedOut(lockoutUntil);
    }

    final saltB64 = await _storage.read(key: _pinSaltName);
    final hashB64 = await _storage.read(key: _pinHashName);
    if (saltB64 == null || hashB64 == null) {
      return const PinVerificationResult.failure(attempts: 0);
    }

    final salt = Uint8List.fromList(base64Decode(saltB64));
    final expected = base64Decode(hashB64);
    final candidate = await derivePinHash(pin, salt);

    if (constantTimeEquals(candidate, expected)) {
      await resetPinAttempts();
      return const PinVerificationResult.success();
    }

    final nextAttempts = (await getFailedPinAttempts()) + 1;
    await _storage.write(key: _pinAttemptsName, value: '$nextAttempts');

    if (nextAttempts >= AppConfig.maxPinAttemptsBeforeLockout) {
      final tier = (nextAttempts - AppConfig.maxPinAttemptsBeforeLockout).clamp(
        0,
        AppConfig.pinLockoutSeconds.length - 1,
      );
      final waitSeconds = AppConfig.pinLockoutSeconds[tier];
      final until = DateTime.now().toUtc().add(Duration(seconds: waitSeconds));
      await _storage.write(
        key: _pinLockoutUntilName,
        value: '${until.millisecondsSinceEpoch}',
      );
      return PinVerificationResult.lockedOut(until, attempts: nextAttempts);
    }

    return PinVerificationResult.failure(attempts: nextAttempts);
  }

  /// Removes all keys and lock material (used by confirmed Delete All Local Data).
  Future<void> deleteAllKeys() async {
    await _storage.delete(key: _dbKeyName);
    await _storage.delete(key: _vaultKeyName);
    await _storage.delete(key: _pinHashName);
    await _storage.delete(key: _pinSaltName);
    await _storage.delete(key: _pinAttemptsName);
    await _storage.delete(key: _pinLockoutUntilName);
    await _storage.delete(key: _checklistDismissedKey);
    await _storage.delete(key: _emergencyTipShownKey);
  }

  Future<bool> isChecklistDismissed() async {
    return (await _storage.read(key: _checklistDismissedKey)) == '1';
  }

  Future<void> setChecklistDismissed(bool dismissed) async {
    await _storage.write(
      key: _checklistDismissedKey,
      value: dismissed ? '1' : '0',
    );
  }

  Future<bool> isEmergencyTipShown() async {
    return (await _storage.read(key: _emergencyTipShownKey)) == '1';
  }

  Future<void> setEmergencyTipShown() async {
    await _storage.write(key: _emergencyTipShownKey, value: '1');
  }

  /// Toggles Android `FLAG_SECURE` to protect recent-apps preview & screenshots.
  Future<void> setSecureScreenEnabled(bool enabled) async {
    try {
      await _securityChannel.invokeMethod<bool>('setSecureScreen', {
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Host tests / non-Android platforms safely ignore this.
    } on PlatformException {
      // Do not crash UI if platform rejects flag update.
    }
  }
}

final class PinVerificationResult {
  const PinVerificationResult._({
    required this.isValid,
    this.isLockedOut = false,
    this.lockoutUntil,
    this.attempts = 0,
  });

  const PinVerificationResult.success() : this._(isValid: true);
  const PinVerificationResult.failure({required int attempts})
    : this._(isValid: false, attempts: attempts);
  const PinVerificationResult.lockedOut(
    DateTime until, {
    int attempts = AppConfig.maxPinAttemptsBeforeLockout,
  }) : this._(
         isValid: false,
         isLockedOut: true,
         lockoutUntil: until,
         attempts: attempts,
       );

  final bool isValid;
  final bool isLockedOut;
  final DateTime? lockoutUntil;
  final int attempts;
}
