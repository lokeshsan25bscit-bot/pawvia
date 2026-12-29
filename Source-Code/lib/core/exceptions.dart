/// Base exception for domain and persistence errors in Pawwia.
class PawwiaException implements Exception {
  const PawwiaException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthException extends PawwiaException {
  const AuthException(super.message);
}

class AuthorizationException extends PawwiaException {
  const AuthorizationException(
    super.message,
  );
}

class ValidationException extends PawwiaException {
  const ValidationException(super.message);
}

class NotFoundException extends PawwiaException {
  const NotFoundException(super.message);
}

class StorageException extends PawwiaException {
  const StorageException(super.message);
}
