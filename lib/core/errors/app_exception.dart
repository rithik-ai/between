class AppException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic details;

  const AppException(this.message, {this.statusCode, this.details});

  @override
  String toString() => message;
}

class AuthException extends AppException {
  const AuthException(super.message, {super.statusCode, super.details});
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'Unable to reach the server. Please check your connection.']);
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.statusCode, super.details});
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'The requested resource was not found.'])
      : super(statusCode: 404);
}
