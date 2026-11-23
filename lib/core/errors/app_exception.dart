/// Base sealed exception hierarchy for the Xiaomi Scale Analytics application.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() {
    final type = runtimeType;
    if (cause != null) {
      return '$type: $message (cause: $cause)';
    }
    return '$type: $message';
  }
}

final class DatabaseException extends AppException {
  const DatabaseException(super.message, {super.cause, super.stackTrace});
}

final class BackupException extends AppException {
  const BackupException(super.message, {super.cause, super.stackTrace});
}

final class BleException extends AppException {
  const BleException(super.message, {super.cause, super.stackTrace});
}

final class BiometricsException extends AppException {
  const BiometricsException(super.message, {super.cause, super.stackTrace});
}

final class ExportException extends AppException {
  const ExportException(super.message, {super.cause, super.stackTrace});
}

final class ValidationException extends AppException {
  const ValidationException(super.message, {super.cause, super.stackTrace});
}
