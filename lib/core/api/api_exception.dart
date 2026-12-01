/// Mirrors the web app's ApiError — a status code plus the backend's
/// human-readable `message` field (AllExceptionsFilter's response shape:
/// `{ statusCode, message, error, timestamp, path }`).
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}
