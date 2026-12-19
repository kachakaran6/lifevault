import 'package:intl/intl.dart';

/// Pure, deterministic utilities for formatting, masking, and validation.
abstract final class AppFormatters {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, HH:mm');

  static String formatDate(DateTime? date, {String fallback = 'Not provided'}) {
    if (date == null) return fallback;
    return _dateFormat.format(date.toLocal());
  }

  static String formatDateTime(
    DateTime? date, {
    String fallback = 'Not recorded',
  }) {
    if (date == null) return fallback;
    return _dateTimeFormat.format(date.toLocal());
  }

  static String formatIsoDate(String? iso, {String fallback = 'Not provided'}) {
    if (iso == null || iso.trim().isEmpty) return fallback;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return _dateFormat.format(parsed.toLocal());
  }

  static String formatBytes(int bytes) {
    if (bytes < 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Calculates age in full years from DOB; returns null if DOB is null or future.
  static int? calculateAgeYears(DateTime? dob, {DateTime? now}) {
    if (dob == null) return null;
    final ref = now ?? DateTime.now();
    if (dob.isAfter(ref)) return null;
    var age = ref.year - dob.year;
    if (ref.month < dob.month ||
        (ref.month == dob.month && ref.day < dob.day)) {
      age--;
    }
    return age >= 0 ? age : null;
  }

  /// Returns a masked version of sensitive identifiers (policy, ID numbers).
  /// Example: "POL-12345678" -> "••••••••5678".
  static String maskSensitiveNumber(String? value, {int visibleTail = 4}) {
    if (value == null || value.trim().isEmpty) return 'Not provided';
    final clean = value.trim();
    if (clean.length <= visibleTail) {
      return '•' * clean.length;
    }
    final maskLen = (clean.length - visibleTail).clamp(4, 12);
    final tail = clean.substring(clean.length - visibleTail);
    return '${'•' * maskLen}$tail';
  }

  /// Normalizes an international/Indian phone number for tel:/sms: URIs.
  /// Preserves leading '+' and digits only.
  static String sanitizePhoneForUri(String phone) {
    final trimmed = phone.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return hasPlus ? '+$digits' : digits;
  }

  /// Basic international phone validation (7 to 15 digits).
  static bool isValidPhone(String? phone) {
    if (phone == null || phone.trim().isEmpty) return false;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 7 && digits.length <= 15;
  }

  /// Returns lowercase file extension without dot, or empty string.
  static String fileExtension(String fileName) {
    final idx = fileName.lastIndexOf('.');
    if (idx < 0 || idx == fileName.length - 1) return '';
    return fileName.substring(idx + 1).toLowerCase();
  }

  /// Maps supported extension to canonical MIME type.
  static String? mimeTypeForExtension(String ext) {
    return switch (ext.toLowerCase()) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      _ => null,
    };
  }
}
