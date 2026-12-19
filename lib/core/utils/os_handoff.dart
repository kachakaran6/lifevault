import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../errors/app_failure.dart';
import 'formatters.dart';

/// Safe OS handoffs for dialler, SMS, and maps.
/// Never claims a call/message/route succeeded; returns control to the OS app.
abstract final class OsHandoff {
  static Future<Result<void>> dialPhone(String rawPhone) async {
    final sanitized = AppFormatters.sanitizePhoneForUri(rawPhone);
    if (sanitized.isEmpty) {
      return const Failure(
        AppFailure(
          code: FailureCode.validation,
          message: 'No valid phone number saved.',
        ),
      );
    }
    final uri = Uri(scheme: 'tel', path: sanitized);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return const Failure(
          AppFailure(
            code: FailureCode.handoffUnavailable,
            message: 'No phone dialler app could be opened.',
            recoveryHint: 'Use the saved number displayed on screen.',
          ),
        );
      }
      return const Success(null);
    } catch (_) {
      return const Failure(
        AppFailure(
          code: FailureCode.handoffUnavailable,
          message: 'Could not open the phone dialler.',
          recoveryHint: 'Dial the displayed number manually.',
        ),
      );
    }
  }

  static Future<Result<void>> sendSms(String rawPhone, {String? body}) async {
    final sanitized = AppFormatters.sanitizePhoneForUri(rawPhone);
    if (sanitized.isEmpty) {
      return const Failure(
        AppFailure(
          code: FailureCode.validation,
          message: 'No valid phone number saved.',
        ),
      );
    }
    final uri = Uri(
      scheme: 'sms',
      path: sanitized,
      queryParameters: body != null && body.isNotEmpty ? {'body': body} : null,
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return const Failure(
          AppFailure(
            code: FailureCode.handoffUnavailable,
            message: 'No messaging app could be opened.',
          ),
        );
      }
      return const Success(null);
    } catch (_) {
      return const Failure(
        AppFailure(
          code: FailureCode.handoffUnavailable,
          message: 'Could not open the messaging app.',
        ),
      );
    }
  }

  static Future<Result<void>> openMaps({
    required String label,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    final Uri uri;
    if (latitude != null && longitude != null) {
      uri = Uri.parse(
        'geo:$latitude,$longitude?q=$latitude,$longitude(${Uri.encodeComponent(label)})',
      );
    } else if (address != null && address.trim().isNotEmpty) {
      uri = Uri.parse(
        'geo:0,0?q=${Uri.encodeComponent('${label.trim()}, ${address.trim()}')}',
      );
    } else {
      return const Failure(
        AppFailure(
          code: FailureCode.validation,
          message: 'No address or coordinates saved for this location.',
        ),
      );
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return const Failure(
          AppFailure(
            code: FailureCode.handoffUnavailable,
            message: 'No maps app is available offline on this device.',
            recoveryHint: 'Use the saved address and phone number shown.',
          ),
        );
      }
      return const Success(null);
    } catch (_) {
      return const Failure(
        AppFailure(
          code: FailureCode.handoffUnavailable,
          message: 'Could not hand off to a maps app.',
          recoveryHint: 'Use the saved address shown on screen.',
        ),
      );
    }
  }

  static void showResultSnackBar(BuildContext context, Result<void> result) {
    if (result case Failure(:final failure)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.recoveryHint != null
                ? '${failure.message} ${failure.recoveryHint}'
                : failure.message,
          ),
        ),
      );
    }
  }
}
