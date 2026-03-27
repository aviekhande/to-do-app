// lib/core/error/failures.dart
//
// Failure hierarchy for the domain layer.
// Repository methods return Either<Failure, T> so callers never throw.

import 'package:equatable/equatable.dart';

/// Base failure — all domain errors extend this.
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Something went wrong talking to the local SQLite DB.
class LocalStorageFailure extends Failure {
  const LocalStorageFailure(super.message);
}

/// Something went wrong talking to Firebase / the remote API.
class RemoteFailure extends Failure {
  const RemoteFailure(super.message);
}

/// The device has no internet connection.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

/// An unexpected error that doesn't fit other categories.
class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
