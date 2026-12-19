/// Typed failure categories matching ARCHITECTURE.md.
/// UI messages are actionable and never expose sensitive internals or PII.
enum FailureCode {
  validation,
  notFound,
  storageFull,
  unsupportedFile,
  fileTooLarge,
  encryptionError,
  keyUnavailable,
  corruptBackup,
  wrongPassphrase,
  incompatibleVersion,
  migrationError,
  databaseError,
  handoffUnavailable,
  permissionDenied,
  lockedOut,
  cancelled,
  unknown,
}

final class AppFailure implements Exception {
  const AppFailure({
    required this.code,
    required this.message,
    this.recoveryHint,
  });

  final FailureCode code;
  final String message;
  final String? recoveryHint;

  @override
  String toString() => 'AppFailure($code: $message)';
}

/// Explicit Result type to avoid swallowed exceptions across layers.
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.failure);
  final AppFailure failure;
}
