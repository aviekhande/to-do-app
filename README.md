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
