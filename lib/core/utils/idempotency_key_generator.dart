// lib/core/utils/idempotency_key_generator.dart
//
// Generates a deterministic idempotency key for each queue operation.
//
// Algorithm:
//   SHA-256( taskId + actionType + timestamp-millis )
//
// Using SHA-256 ensures:
//   • Uniqueness per (task, action, time) combination
//   • Fixed-length output regardless of input size
//   • Collision resistance (no duplicate keys by accident)
//
// The key is stored in the queue table and sent with the remote request so
// the server can de-duplicate retried operations.

import 'dart:convert';
import 'package:crypto/crypto.dart';

class IdempotencyKeyGenerator {
  IdempotencyKeyGenerator._();

  /// Returns a SHA-256 hex string of: taskId + actionType + timestampMillis
  static String generate({
    required String taskId,
    required String actionType,
    required int timestampMillis,
  }) {
    final raw = '$taskId:$actionType:$timestampMillis';
    final bytes = utf8.encode(raw);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
