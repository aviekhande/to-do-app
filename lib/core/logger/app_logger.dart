// lib/core/logger/app_logger.dart
//
// Centralized logger using the `logger` package.
// All log calls across the app route through here so we get
// consistent formatting and can swap the sink (e.g. Crashlytics) later.

import 'package:logger/logger.dart';

class AppLogger {
  AppLogger._();

  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  static void d(String message) => _logger.d(message);
  static void i(String message) => _logger.i(message);
  static void w(String message) => _logger.w(message);
  static void e(String message, {Object? error, StackTrace? stackTrace}) =>
      _logger.e(message, error: error, stackTrace: stackTrace);

  // ── Sync-specific helpers ──────────────────────────────────────────────────

  static void syncStart(int queueSize) =>
      _logger.i('🔄 [SYNC] Starting sync — queue size: $queueSize');

  static void syncSuccess(String idempotencyKey) =>
      _logger.i('✅ [SYNC] Operation succeeded — key: $idempotencyKey');

  static void syncFailed(String idempotencyKey, Object error) =>
      _logger.w('❌ [SYNC] Operation failed — key: $idempotencyKey | error: $error');

  static void syncRetry(String idempotencyKey, int retryCount) =>
      _logger.w('♻️ [SYNC] Retrying — key: $idempotencyKey | attempt: $retryCount');

  static void syncMetrics({
    required int totalSynced,
    required int totalFailed,
    required int pendingQueue,
  }) =>
      _logger.i(
        '📊 [SYNC METRICS] synced=$totalSynced | failed=$totalFailed | pending=$pendingQueue',
      );
}
