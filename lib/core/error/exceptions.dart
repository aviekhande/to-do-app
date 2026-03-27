// lib/core/error/exceptions.dart
//
// Exceptions thrown by the data layer (datasources).
// They are caught by repositories and converted to Failure objects.

class LocalStorageException implements Exception {
  final String message;
  const LocalStorageException(this.message);
  @override
  String toString() => 'LocalStorageException: $message';
}

class RemoteException implements Exception {
  final String message;
  final int? statusCode;
  const RemoteException(this.message, {this.statusCode});
  @override
  String toString() => 'RemoteException($statusCode): $message';
}

class NetworkException implements Exception {
  const NetworkException();
  @override
  String toString() => 'NetworkException: No internet connection';
}
