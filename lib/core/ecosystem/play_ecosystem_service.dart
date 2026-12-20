import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

class PackageMetadata {
  const PackageMetadata({
    required this.appName,
    required this.packageName,
    required this.versionName,
    required this.buildNumber,
  });

  final String appName;
  final String packageName;
  final String versionName;
  final int buildNumber;

  String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  String get formattedVersion => 'Version $versionName (Build $buildNumber)';
}

/// Bridge to native Google Play In-App Updates, In-App Review,
/// PackageManager metadata, Android Sharesheet, and Play Store listing.
class PlayEcosystemService {
  PlayEcosystemService({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions()) {
    _channel.setMethodCallHandler(_handleNativeCallback);
  }

  static const _channel = MethodChannel('com.samyukt.lifefvault/ecosystem');
  static const _lastReviewAttemptKey = 'lv_last_review_attempt_ms_v1';
  static const int reviewCooldownDays = 15;

  final FlutterSecureStorage _storage;
  bool _reviewRequestedThisSession = false;
  VoidCallback? onFlexibleUpdateDownloaded;

  Future<void> _handleNativeCallback(MethodCall call) async {
    if (call.method == 'onUpdateStateChanged') {
      final args = call.arguments as Map?;
      if (args?['state'] == 'downloaded') {
        onFlexibleUpdateDownloaded?.call();
      }
    }
  }

  Future<PackageMetadata> getPackageMetadata() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getPackageMetadata',
      );
      if (map != null) {
        return PackageMetadata(
          appName: (map['appName'] as String?)?.trim().isNotEmpty == true
              ? map['appName'] as String
              : AppConfig.appName,
          packageName:
              (map['packageName'] as String?)?.trim().isNotEmpty == true
              ? map['packageName'] as String
              : AppConfig.applicationId,
          versionName:
              (map['versionName'] as String?)?.trim().isNotEmpty == true
              ? map['versionName'] as String
              : '1.0.0',
          buildNumber: (map['buildNumber'] as num?)?.toInt() ?? 1,
        );
      }
    } catch (_) {
      // Fallback for host unit tests or non-Android environments.
    }
    return const PackageMetadata(
      appName: AppConfig.appName,
      packageName: AppConfig.applicationId,
      versionName: '1.0.0',
      buildNumber: 1,
    );
  }

  Future<void> checkAndStartUpdate() async {
    try {
      await _channel.invokeMethod<Map>('checkAndStartUpdate');
    } catch (_) {
      // Gracefully ignore offline / non-Play / test environments.
    }
  }

  Future<void> completeFlexibleUpdate() async {
    try {
      await _channel.invokeMethod<bool>('completeFlexibleUpdate');
    } catch (_) {}
  }

  /// Pure cooldown check helper (tested directly in unit tests).
  static bool isReviewCooldownElapsed({
    required DateTime? lastAttemptUtc,
    required DateTime nowUtc,
  }) {
    if (lastAttemptUtc == null) return true;
    return nowUtc.difference(lastAttemptUtc).inDays >= reviewCooldownDays;
  }

  /// Requests native Play In-App Review only when engaged AND 15-day cooldown elapsed.
  Future<void> maybeRequestInAppReview({required bool hasEngaged}) async {
    if (!hasEngaged || _reviewRequestedThisSession) return;
    try {
      final raw = await _storage.read(key: _lastReviewAttemptKey);
      final ms = int.tryParse(raw ?? '');
      final lastAttempt = ms != null
          ? DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
          : null;
      final now = DateTime.now().toUtc();
      if (!isReviewCooldownElapsed(lastAttemptUtc: lastAttempt, nowUtc: now)) {
        return;
      }

      _reviewRequestedThisSession = true;
      await _storage.write(
        key: _lastReviewAttemptKey,
        value: '${now.millisecondsSinceEpoch}',
      );
      await _channel.invokeMethod<bool>('requestInAppReview');
    } catch (_) {
      // Never disrupt normal app flow on Play Review failure.
    }
  }

  /// Builds dynamic application-specific sharing copy.
  static String buildShareMessage(PackageMetadata meta) {
    return 'Discover ${meta.appName} — Offline personal & family medical emergency folder.\n\n'
        'Explore the app and try it today:\n'
        '${meta.playStoreUrl}\n\n'
        'Made with care by Samyukt.';
  }

  Future<void> shareApp() async {
    final meta = await getPackageMetadata();
    final message = buildShareMessage(meta);
    try {
      await _channel.invokeMethod<bool>('shareApp', {
        'text': message,
        'subject': meta.appName,
      });
    } catch (_) {}
  }

  Future<void> rateNow() async {
    final meta = await getPackageMetadata();
    try {
      await _channel.invokeMethod<bool>('openPlayStoreListing', {
        'packageName': meta.packageName,
      });
    } catch (_) {}
  }

  Future<void> openSamyuktWebsite() async {
    final uri = Uri.parse('https://samyukt.pro');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
