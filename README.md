# 📱 Offline-First To-Do App (Flutter)

## 🚀 Overview

This project implements a **production-grade offline-first architecture** using Flutter. The application ensures seamless user experience by supporting **offline reads, offline writes, and reliable background synchronization** with a Firebase backend.

The system is designed to handle **network failures gracefully**, ensuring no data loss and consistent syncing once connectivity is restored.

---

## 🎯 Objective

To demonstrate:

* Offline-first thinking
* Data durability
* Reliable sync with retry mechanism
* Idempotency handling
* Conflict resolution
* Observability through logs and metrics

---

## 🧱 Tech Stack

* **Flutter** – UI Framework
* **Bloc** – State Management
* **Sqflite** – Local persistence (offline support)
* **Firebase Firestore** – Remote backend
* **get_it** – Dependency Injection
* **Dio/HTTP** – Networking
* **Logger** – Debug logging

---

## 📁 Project Architecture

The project follows **Clean Architecture** principles:

```
lib/
 ┣ core/
 ┃ ┣ error/
 ┃ ┣ network/
 ┃ ┣ utils/
 ┃ ┗ logger/
 ┣ data/
 ┃ ┣ datasources/
 ┃ ┃ ┣ local/
 ┃ ┃ ┗ remote/
 ┃ ┣ models/
 ┃ ┣ repositories/
 ┃ ┗ queue/
 ┣ domain/
 ┃ ┣ entities/
 ┃ ┣ repositories/
 ┃ ┗ usecases/
 ┣ presentation/
 ┃ ┣ bloc/
 ┃ ┣ pages/
 ┃ ┗ widgets/
 ┣ di/
 ┗ main.dart
```

---

## ⚙️ Key Features

### 1. Local-First UX

* Tasks are loaded instantly from **local database (Sqflite)**
* Background sync updates UI with latest server data

---

### 2. Offline Writes (Queue System)

When user performs:

* Add Task
* Update Task
* Delete Task

👉 Action is stored in a **persistent queue (Sqflite)**

---

### 3. Sync Engine

A background **SyncService**:

* Runs on app start
* Runs when network reconnects
* Processes queued actions in FIFO order

---

### 4. Retry Mechanism

* Failed sync operations are retried once
* Uses basic exponential backoff
* Retry count is tracked

---

### 5. Idempotency

Each operation includes an **idempotency key**:

```
hash(taskId + actionType + timestamp)
```

This ensures:

* No duplicate operations
* Safe retries

---

### 6. Conflict Resolution

Strategy used: **Last Write Wins**

* Based on `updatedAt` timestamp
* Most recent update overwrites older data

**Reason:**

* Simple to implement
* Suitable for to-do apps with low conflict complexity

---

### 7. Observability (Logging & Metrics)

Logs include:

* Queue size before sync
* Sync success/failure
* Retry attempts

Counters:

* `totalSynced`
* `totalFailed`
* `pendingQueue`

---

### 8. Persistence & Durability

* Queue is stored in **Sqflite**
* Survives app restarts
* Ensures no data loss

---

## 🔄 Data Flow

```
User Action
   ↓
Update Local DB (Instant UI)
   ↓
Add to Queue
   ↓
Sync Service (Background)
   ↓
Firebase Firestore
   ↓
Update Local DB
```

---

## 🧪 Verification Scenarios

### ✅ Scenario 1: Offline Add Task

* Turn OFF internet
* Add task
* Restart app
* Turn ON internet
  ✔ Task syncs automatically

---

### ✅ Scenario 2: Offline Update

* Update task while offline
  ✔ Synced after reconnect

---

### ✅ Scenario 3: Retry Mechanism

* Simulate API failure
  ✔ Retry happens and succeeds

---

### ✅ Logs Example

```
[Sync] Queue Size: 3
[Sync] Processing ADD task
[Sync] Success
[Sync] Retry Attempt: 1
[Sync] Failed → Retrying
```

---

## 🎁 Bonus Features

* ⏳ Cache TTL (5 minutes)
* 🧪 Unit test for idempotency key
* 🧹 Queue deduplication

---

## ⚖️ Tradeoffs

| Decision          | Reason                           |
| ----------------- | -------------------------------- |
| Sqflite over Hive | Structured queries + reliability |
| Last Write Wins   | Simplicity                       |
| Single retry      | Keeps logic simple for demo      |
| FIFO queue        | Predictable sync order           |

---

## ⚠️ Limitations

* No real-time conflict merging
* Limited retry strategy (only 1 retry)
* No background isolate for heavy sync
* No push-based sync triggers

---

## 🔮 Future Improvements

* Add exponential retry with multiple attempts
* Implement conflict merging strategy
* Add background sync using isolates
* Use connectivity_plus for better network detection
* Add UI indicators for sync status

---

## 🔧 Setup Instructions

### 1. Clone Repo

```
git clone <repo_url>
cd project
```

### 2. Install Dependencies

```
flutter pub get
```

### 3. Firebase Setup

* Create Firebase project
* Add Android/iOS app
* Download `google-services.json` / `GoogleService-Info.plist`
* Enable Firestore

---

### 4. Run App

```
flutter run
```

---

## 🤖 AI Prompt Log

### 1) Prompt:

* Generated project architecture and sync design

**Decision:** Accepted
**Why:** Matches clean architecture + assignment requirements

---

### 2) Prompt:

* Improved sync queue and retry logic

**Decision:** Modified
**Why:** Adjusted for simplicity and clarity

---

### 3) Prompt:

* Idempotency implementation

**Decision:** Accepted
**Why:** Ensures safe retries

---

## 🧪 Verification Evidence

* Screenshots of offline scenarios
* Logs showing:

  * Queue size changes
  * Sync success/failure
  * Retry attempts

---

## 🧑‍💻 Author

**Avinash Ekhande**
Flutter Developer

---

## 📌 Conclusion

This project demonstrates a **robust offline-first architecture** with:

* Reliable data sync
* Durable queue system
* Production-level design principles

It reflects real-world mobile app challenges and solutions.
# Offline-First To-Do App

A production-grade Flutter application demonstrating an offline-first architecture with Firebase Firestore as the remote backend and SQLite (Sqflite) as the local persistent store.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Tech Stack](#tech-stack)
3. [Project Structure](#project-structure)
4. [Flow Diagrams](#flow-diagrams)
5. [SQLite Schema](#sqlite-schema)
6. [Firebase Setup](#firebase-setup)
7. [Sync Engine Deep-Dive](#sync-engine-deep-dive)
8. [Conflict Resolution](#conflict-resolution)
9. [Idempotency](#idempotency)
10. [Observability](#observability)
11. [TTL / Cache Expiry](#ttl--cache-expiry)
12. [Verification Scenarios](#verification-scenarios)
13. [Running Tests](#running-tests)
14. [Tradeoffs & Limitations](#tradeoffs--limitations)
15. [Future Improvements](#future-improvements)
16. [AI Prompt Log](#ai-prompt-log)

---

## Architecture Overview

The project follows **Strict Clean Architecture** with three layers:

```
┌─────────────────────────────────────┐
│       Presentation Layer            │
│  TaskBloc · NetworkBloc · Widgets   │
│  (Flutter, knows domain entities)   │
└──────────────┬──────────────────────┘
               │ calls use-cases
┌──────────────▼──────────────────────┐
│         Domain Layer                │
│  TaskEntity · TaskRepository (abs)  │
│  GetLocalTasksUseCase · AddTask…    │
│  (Pure Dart — zero Flutter deps)    │
└──────────────┬──────────────────────┘
               │ implements repository
┌──────────────▼──────────────────────┐
│           Data Layer                │
│  TaskRepositoryImpl                 │
│  TaskLocalDataSource (Sqflite)      │
│  TaskRemoteDataSource (Firestore)   │
│  SyncService · SyncQueue            │
└─────────────────────────────────────┘
```

**Dependency Rule:** each layer only depends on the layer directly below it. The domain layer has zero external dependencies.

---

## Tech Stack

| Concern            | Library                    |
|--------------------|----------------------------|
| State Management   | flutter_bloc 8.x           |
| Dependency Injection | get_it 7.x               |
| Local Storage      | sqflite 2.x                |
| Remote Backend     | cloud_firestore 5.x        |
| Network Detection  | connectivity_plus 6.x      |
| UUID generation    | uuid 4.x                   |
| Idempotency hashing| crypto 3.x (SHA-256)       |
| Logging            | logger 2.x                 |
| Testing mocks      | mocktail 1.x               |

---

## Project Structure

```
lib/
├── core/
│   ├── error/
│   │   ├── exceptions.dart      # Data-layer exceptions
│   │   └── failures.dart        # Domain-layer failures
│   ├── logger/
│   │   └── app_logger.dart      # Centralized logging + sync-specific helpers
│   ├── network/
│   │   └── network_info.dart    # Connectivity abstraction
│   └── utils/
│       └── idempotency_key_generator.dart  # SHA-256 keygen
│
├── data/
│   ├── datasources/
│   │   ├── local/
│   │   │   ├── local_database.dart          # SQLite schema + raw ops
│   │   │   └── task_local_datasource.dart   # Type-safe local ops
│   │   └── remote/
│   │       └── task_remote_datasource.dart  # Firestore CRUD
│   ├── models/
│   │   └── task_model.dart       # SQLite ↔ Firestore serialization
│   ├── queue/
│   │   ├── sync_queue_item.dart  # Queue row model
│   │   ├── sync_metrics.dart     # In-memory counters
│   │   └── sync_service.dart     # Core offline sync engine
│   └── repositories/
│       └── task_repository_impl.dart  # Offline-first logic + LWW
│
├── domain/
│   ├── entities/
│   │   └── task_entity.dart
│   ├── repositories/
│   │   └── task_repository.dart  # Abstract contract
│   └── usecases/
│       └── task_usecases.dart    # One class per use-case
│
├── presentation/
│   ├── bloc/
│   │   ├── task_bloc.dart        # Task state management + optimistic UI
│   │   └── network_bloc.dart     # Connectivity watcher → triggers sync
│   ├── pages/
│   │   └── task_list_page.dart
│   └── widgets/
│       ├── task_card.dart
│       ├── add_task_dialog.dart
│       └── sync_status_banner.dart
│
├── di/
│   └── injection_container.dart  # get_it wiring
│
├── firebase_options.dart          # Auto-generated by flutterfire CLI
└── main.dart
```

---

## Flow Diagrams

### Read Flow (Local-First)

```
App Open
   │
   ▼
TaskBloc.LoadTasksEvent
   │
   ├──► [1] SQLite.getAllTasks()
   │         └──► emit TaskLoaded(localTasks, isSyncing: true)
   │                   └──► UI renders instantly ✅
   │
   ├──► [2] SyncService.processPendingQueue()  ← background
   │         └──► flush any offline writes to Firestore
   │
   └──► [3] Firestore.getAllTasks()
             └──► TaskRepositoryImpl.syncFromRemote()
                       │
                       ├──► For each remote task:
                       │       local == null?   → saveLocal(remote)
                       │       remote newer?    → updateLocal(remote)   ← LWW
                       │       local newer?     → do nothing (queue will push)
                       │
                       └──► emit TaskLoaded(mergedTasks, isSyncing: false) ✅
```

### Write Flow (Offline-First)

```
User Action (add/update/delete)
   │
   ▼
TaskBloc.AddTaskEvent
   │
   ├──► [1] Optimistic UI update (instant feedback)
   │
   ├──► [2] TaskRepositoryImpl.addTask()
   │           │
   │           ├──► SQLite.insert(task, isSynced=false)
   │           │
   │           └──► SQLite.insert(sync_queue, {
   │                   actionType: 'add',
   │                   payload: taskJson,
   │                   idempotencyKey: sha256(taskId+action+ts),
   │                   retryCount: 0
   │                })
   │
   └──► [3] SyncService.processPendingQueue()
               │
               ├── Online?
               │     └──► Firestore.addTask(idempotencyKey)
               │               ├── Success → dequeue + markSynced
               │               └── Failure → incrementRetry + backoff
               └── Offline?
                     └──► Item stays in queue (survives restart via SQLite)
```

### Retry / Backoff Flow

```
processPendingQueue()
   │
   For each item in queue (FIFO):
   │
   ├── retryCount >= 5? → skip (defer to next session)
   │
   ├── Execute remote op
   │     ├── Success
   │     │     ├── dequeue(item.id)
   │     │     ├── markSynced(task.id)
   │     │     └── metrics.recordSuccess()
   │     │
   │     └── Failure
   │           ├── incrementRetry(item.id)
   │           ├── metrics.recordFailure()
   │           └── delay = min(500 * 2^retryCount, 30000) ms
   │                 retry 1 →   500ms
   │                 retry 2 →  1000ms
   │                 retry 3 →  2000ms
   │                 retry 4 →  4000ms
   │                 retry 5 → deferred
   │
   └── Log metrics (totalSynced, totalFailed, pendingQueue)
```

---

## SQLite Schema

```sql
-- Task cache table
CREATE TABLE tasks (
  id            TEXT PRIMARY KEY,
  title         TEXT NOT NULL,
  description   TEXT NOT NULL,
  is_completed  INTEGER NOT NULL DEFAULT 0,  -- 0=false, 1=true
  updated_at    INTEGER NOT NULL,             -- epoch millis (for LWW)
  is_synced     INTEGER NOT NULL DEFAULT 0   -- 0=pending, 1=synced
);

-- Offline write queue (survives app restart)
CREATE TABLE sync_queue (
  id               TEXT PRIMARY KEY,
  action_type      TEXT NOT NULL,      -- 'add' | 'update' | 'delete'
  payload          TEXT NOT NULL,      -- JSON-encoded task data
  retry_count      INTEGER NOT NULL DEFAULT 0,
  created_at       INTEGER NOT NULL,   -- epoch millis (FIFO ordering)
  idempotency_key  TEXT NOT NULL UNIQUE -- SHA-256 prevents duplicate ops
);

-- FIFO index
CREATE INDEX idx_sync_queue_created_at ON sync_queue (created_at ASC);
```

**Why INTEGER for booleans?** SQLite has no native BOOLEAN type; INTEGER 0/1 is the idiomatic approach and is efficient.

**Why epoch millis for timestamps?** Avoids timezone parsing issues. All timestamps are stored/compared as UTC millis.

---

## Firebase Setup

### Step 1: Create Firebase project

1. Go to [console.firebase.google.com](https://console.firebase.google.com)
2. Create a new project (or use an existing one)
3. Enable **Cloud Firestore** in the Firebase console
4. Set Firestore rules for development:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /tasks/{taskId} {
      allow read, write: if true; // TODO: add auth in production
    }
  }
}
```

### Step 2: Add Flutter app

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure (auto-generates lib/firebase_options.dart)
flutterfire configure --project=YOUR_PROJECT_ID
```

### Step 3: Install dependencies

```bash
flutter pub get
```

### Step 4: Run the app

```bash
flutter run
```

### Firestore Document Structure

```
Collection: tasks
└── {taskId}  (document ID = task UUID)
    ├── id            : String
    ├── title         : String
    ├── description   : String
    ├── isCompleted   : Boolean
    ├── updatedAt     : Number (epoch millis)
    └── idempotencyKey: String (last write's key)
```

---

## Sync Engine Deep-Dive

The `SyncService` is the heart of the offline-first architecture:

```dart
class SyncService {
  Future<void> processPendingQueue() async {
    if (_isSyncing) return; // Concurrency guard
    _isSyncing = true;
    try {
      final queue = await _local.getPendingQueue(); // FIFO from SQLite
      AppLogger.syncStart(queue.length);            // §8 observability
      for (final item in queue) {
        await _processItem(item);
      }
      AppLogger.syncMetrics(...);
    } finally {
      _isSyncing = false;
    }
  }
}
```

**Triggered from:**
- `main()` on app start (flush queued ops from previous session)
- `NetworkBloc` on connectivity change from disconnected → connected
- After every write operation (opportunistic)

---

## Conflict Resolution

**Strategy: Last Write Wins (LWW) based on `updatedAt`**

During `syncFromRemote()`, for each task returned by Firestore:

```
remote.updatedAt > local.updatedAt → remote wins (overwrite local)
local.updatedAt >= remote.updatedAt → local wins (do nothing; queue will push)
```

### Why LWW?

| Criterion | Assessment |
|-----------|-----------|
| Simplicity | ✅ Easy to implement and reason about |
| Correctness for To-Do | ✅ Tasks are single-user or loosely collaborative |
| No server round-trip | ✅ Resolved entirely on client using timestamps |
| Merge complexity | ✅ None needed for simple task fields |

**Rejected alternatives:**

- **Operational Transformation (OT)** — massive complexity, designed for collaborative text editors. Overkill for a to-do app.
- **CRDTs** — powerful but requires special data structures. Would complicate the model layer significantly.
- **Server-wins** — loses offline edits, defeating the offline-first goal.
- **Ask the user** — poor UX for background syncing; disruptive.

**Known LWW weakness:** If two devices edit the same task with clock skew, the wrong version might win. Mitigated by using server timestamps in production (see Future Improvements).

---

## Idempotency

Every queue operation gets a unique idempotency key:

```dart
// SHA-256(taskId + ":" + actionType + ":" + timestampMillis)
final key = IdempotencyKeyGenerator.generate(
  taskId: task.id,
  actionType: 'add',
  timestampMillis: DateTime.now().millisecondsSinceEpoch,
);
```

**Why SHA-256?**
- Fixed 64-char output regardless of input size
- Collision-resistant (2^256 space)
- Deterministic — same inputs always produce the same key
- Fast enough for client-side use

**Deduplication layers:**

1. **SQLite UNIQUE constraint** on `idempotency_key` column — `ConflictAlgorithm.ignore` silently drops duplicate inserts at the DB level
2. **Key sent to Firestore** — stored in the document so a Cloud Function could check it
3. **Concurrency guard** in SyncService — `_isSyncing` flag prevents parallel runs

---

## Observability

All sync operations are logged via `AppLogger`:

| Event | Log Level | Method |
|-------|-----------|--------|
| Sync start + queue size | INFO | `AppLogger.syncStart(queueSize)` |
| Successful remote op | INFO | `AppLogger.syncSuccess(key)` |
| Failed remote op | WARN | `AppLogger.syncFailed(key, error)` |
| Retry attempt | WARN | `AppLogger.syncRetry(key, retryCount)` |
| Session metrics summary | INFO | `AppLogger.syncMetrics(...)` |

In-memory counters via `SyncMetrics`:

```dart
SyncMetrics.instance.totalSynced   // incremented on each success
SyncMetrics.instance.totalFailed   // incremented on each failure
SyncMetrics.instance.pendingQueue  // set to queue size before each sync
```

---

## TTL / Cache Expiry

The local task cache has a 5-minute TTL for synced tasks (bonus requirement):

```dart
// Deletes synced tasks not updated in the last 5 minutes
await LocalDatabase.instance.evictExpiredCache(ttlMs: 5 * 60 * 1000);
```

Only **synced** tasks are evicted (`is_synced = 1`). Unsynced tasks are never evicted — they would be lost forever since they haven't reached Firestore.

Call `evictExpiredCache()` at app start or on a periodic timer.

---

## Verification Scenarios

### Scenario 1 — Offline add → restart → online → sync

```
1. Disable device WiFi/mobile data
2. Open app → add a task
   └── Task appears in list (isSynced = false, red dot)
   └── sync_queue has 1 row
3. Kill and reopen the app
   └── Task still visible (SQLite persisted it)
   └── Queue still has 1 row
4. Re-enable internet
   └── NetworkBloc fires → SyncService.processPendingQueue()
   └── Logs: "Starting sync — queue size: 1"
   └── Logs: "✅ Operation succeeded"
   └── Task dot turns green (isSynced = true)
```

### Scenario 2 — Offline update → sync

```
1. Disable internet
2. Tap a task → edit title → save
   └── Local DB updated, queue has UPDATE entry
3. Re-enable internet
   └── Sync fires, Firestore document updated
   └── Logs show success
```

### Scenario 3 — Failure → retry → success

```
1. Add a task (online)
2. Mock Firestore to fail for 2 calls (unit test in sync_service_test.dart)
3. First attempt: fails → retryCount=1, backoff=500ms
4. Second attempt: fails → retryCount=2, backoff=1000ms
5. Third attempt: succeeds → dequeued, markSynced
6. Logs print all attempts with backoff durations
```

Run the automated verification:

```bash
flutter test test/integration/verification_scenarios_test.dart -v
```

---

## Running Tests

```bash
# All unit tests
flutter test test/unit/ -v

# Integration / scenario tests
flutter test test/integration/ -v

# All tests
flutter test -v
```

Expected output includes the structured scenario logs:

```
🧪 [SCENARIO 1] ─────────────────────────────
Step 1: Internet OFF
Step 2: Task "offline-task-1" added locally — queue size: 1
Step 3: App restart — local data should survive
Step 4: Internet ON — syncing queue
✅ Synced: offline-task-1 (key: 3f8a2c1d9b7e…)
✅ [SCENARIO 1 PASSED]
```

---

## Tradeoffs & Limitations

### Tradeoffs Made

| Decision | Rationale |
|----------|-----------|
| Last-Write-Wins conflict resolution | Simple, correct for single-user to-do; avoids OT/CRDT complexity |
| SQLite queue over shared_preferences | Survives app restart, supports FIFO ordering, ACID guarantees |
| Optimistic UI updates | Instant feedback; rollback on failure reloads from DB |
| In-memory SyncMetrics | Zero I/O overhead; reset on restart is acceptable |
| Client-side idempotency only | Sufficient for the stated requirements; server-side dedup is a future step |

### Known Limitations

1. **Clock skew** — LWW assumes device clocks are reasonably synchronized. Two devices with drifted clocks could produce incorrect winners.
2. **No auth** — Firestore rules are open. Production requires Firebase Auth and per-user Firestore paths (`/users/{uid}/tasks`).
3. **Single-user** — The conflict resolution strategy is not designed for real-time multi-user collaboration.
4. **No pagination** — `getAllTasks()` loads all documents. Large datasets need Firestore query cursors.
5. **5-minute TTL is aggressive** — Good for demo; production apps should tune this or make it user-configurable.
6. **SyncMetrics reset on restart** — For persistent metrics, use SharedPreferences or a dedicated table.
7. **No background fetch** — iOS/Android background sync requires WorkManager (Android) or BGAppRefreshTask (iOS).

---

## Future Improvements

- [ ] **Firebase Auth** — per-user data isolation with Firestore security rules
- [ ] **Server-side timestamps** — use `FieldValue.serverTimestamp()` for LWW to remove clock skew risk
- [ ] **Cloud Function idempotency check** — server reads the idempotency key from the doc and skips duplicate writes
- [ ] **Background sync** — WorkManager (Android) / BGAppRefreshTask (iOS) for sync when app is closed
- [ ] **Pagination** — Firestore query cursors + infinite scroll in the UI
- [ ] **Persistent metrics** — store totalSynced/totalFailed in SharedPreferences
- [ ] **Conflict UI** — show merge conflict dialog when both local and remote changed simultaneously
- [ ] **Encryption at rest** — encrypt SQLite DB with SQLCipher for sensitive data
- [ ] **Soft deletes** — replace physical deletes with `deletedAt` timestamp to prevent LWW resurrection bugs
- [ ] **Firestore offline persistence** — enable Firestore's own offline cache as a secondary layer

---

## AI Prompt Log

### Prompt 1 (Architecture Decision)
**Prompt:** "Design a clean architecture for an offline-first Flutter app with Firestore. What layers do I need and what goes in each?"

**Decision:** Accepted — three-layer clean architecture (presentation → domain → data) with strict dependency inversion. Domain layer has zero external imports.

**Why:** Enables independent testing of business logic, easy swapping of implementations (e.g., replace Sqflite with Hive), and follows SOLID principles rigorously.

---

### Prompt 2 (Conflict Resolution Strategy)
**Prompt:** "What conflict resolution strategy should I use for an offline-first to-do app? Compare LWW, OT, and CRDTs."

**Decision:** Accepted LWW (Last Write Wins based on `updatedAt` timestamp).

**Why:** OT is designed for collaborative text editing (Google Docs level complexity). CRDTs require specialized data structures incompatible with simple task fields. LWW is correct for the single-user scenario described in the requirements and is trivially implementable without external libraries.

---

### Prompt 3 (Idempotency Key Design)
**Prompt:** "How should I generate idempotency keys for offline operations? Should I use UUID or a hash?"

**Decision:** Accepted SHA-256 hash of `taskId:actionType:timestampMillis`.

**Why:** A plain UUID would be non-deterministic — two code paths could generate different keys for conceptually the same operation (e.g., after a crash + retry). SHA-256 of the operation's defining attributes is deterministic and collision-resistant. The timestamp component ensures add/update/delete on the same task at different times get different keys.

**Rejected:** UUID-only — not deterministic, wouldn't catch duplicates from the same operation path.

---

### Prompt 4 (Queue Design)
**Prompt:** "Should I use a SQLite queue table or a serialized file for the offline write queue?"

**Decision:** Accepted SQLite table with UNIQUE constraint on `idempotency_key`.

**Why:** SQLite provides ACID transactions, FIFO ordering via `created_at` index, atomic `ConflictAlgorithm.ignore` for deduplication, and retry count increment via a single `UPDATE`. A serialized file (JSON, SharedPreferences) would require manual locking, file I/O, and custom deduplication logic.

**Rejected:** SharedPreferences — no ACID, no indexed ordering, value size limits.

---

### Prompt 5 (Retry Strategy)
**Prompt:** "What retry strategy should I use for failed sync operations? Fixed delay, linear backoff, or exponential backoff?"

**Decision:** Accepted exponential backoff: `delay = min(500ms × 2^retryCount, 30s)`.

**Why:** Fixed delay hammers the server when it's under load. Linear backoff can take too long for early retries. Exponential backoff with a cap balances fast recovery for transient errors with server protection under sustained failure.

**Rejected:** Immediate retry — would thrash the network and drain battery. Infinite retry — could spin forever; capped at 5 per session with persistence to next launch.

## 📸 Screenshots

### ➕ Add Task Screen
![Add Task](assets/screenshots/add_task.png)

### 🔄 Sync Popup
![Sync Popup](assets/screenshots/sync_popup.png)

### 📋 Task Page
![Task Page](assets/screenshots/task_page.png)
