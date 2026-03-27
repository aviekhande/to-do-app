// lib/data/queue/sync_metrics.dart
//
// In-memory counters for observability (requirement §8).
// Reset on each app launch — for persistent counters use shared_preferences.

class SyncMetrics {
  SyncMetrics._();
  static final SyncMetrics instance = SyncMetrics._();

  int _totalSynced = 0;
  int _totalFailed = 0;
  int _pendingQueue = 0;

  int get totalSynced => _totalSynced;
  int get totalFailed => _totalFailed;
  int get pendingQueue => _pendingQueue;

  void recordSuccess() => _totalSynced++;
  void recordFailure() => _totalFailed++;
  void setPendingQueue(int count) => _pendingQueue = count;

  Map<String, int> toMap() => {
        'totalSynced': _totalSynced,
        'totalFailed': _totalFailed,
        'pendingQueue': _pendingQueue,
      };

  void reset() {
    _totalSynced = 0;
    _totalFailed = 0;
    _pendingQueue = 0;
  }
}
