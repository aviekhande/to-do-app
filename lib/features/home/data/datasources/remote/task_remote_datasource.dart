// lib/data/datasources/remote/task_remote_datasource.dart
//
// All Firestore interactions live here.
// Collection: "tasks"
// Each document ID = task.id (UUID)
//
// Idempotency:
//   The caller passes an idempotency key which we store in the Firestore doc.
//   A Cloud Function (or server-side check) can use this to skip duplicate writes.
//   On the client side we prevent re-processing via the queue's UNIQUE constraint.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:todo_offline_first/core/error/exceptions.dart';
import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';

abstract class TaskRemoteDataSource {
  Future<List<TaskModel>> getAllTasks();
  Future<void> addTask(TaskModel task, {required String idempotencyKey});
  Future<void> updateTask(TaskModel task, {required String idempotencyKey});
  Future<void> deleteTask(String taskId, {required String idempotencyKey});
}

class TaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  final FirebaseFirestore _firestore;

  static const String _collection = 'tasks';

  TaskRemoteDataSourceImpl(this._firestore);

  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _firestore.collection(_collection);

  // ── Read ───────────────────────────────────────────────────────────────────

  @override
  Future<List<TaskModel>> getAllTasks() async {
    try {
      final snapshot = await _tasksRef.get();
      return snapshot.docs
          .map((doc) => TaskModel.fromFirestore(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      AppLogger.e('Firestore getAllTasks failed', error: e);
      throw RemoteException(e.message ?? 'Firestore error', statusCode: null);
    }
  }

  // ── Write ──────────────────────────────────────────────────────────────────

  @override
  Future<void> addTask(TaskModel task, {required String idempotencyKey}) async {
    try {
      final data = task.toFirestore();
      // Store the idempotency key in the document for server-side dedup
      data['idempotencyKey'] = idempotencyKey;
      await _tasksRef.doc(task.id).set(data);
    } on FirebaseException catch (e) {
      AppLogger.e('Firestore addTask failed', error: e);
      throw RemoteException(e.message ?? 'Firestore error');
    }
  }

  @override
  Future<void> updateTask(
    TaskModel task, {
    required String idempotencyKey,
  }) async {
    try {
      final data = task.toFirestore();
      data['idempotencyKey'] = idempotencyKey;
      // merge: true → partial update; won't clobber fields we don't send
      await _tasksRef.doc(task.id).set(data, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      AppLogger.e('Firestore updateTask failed', error: e);
      throw RemoteException(e.message ?? 'Firestore error');
    }
  }

  @override
  Future<void> deleteTask(
    String taskId, {
    required String idempotencyKey,
  }) async {
    try {
      await _tasksRef.doc(taskId).delete();
    } on FirebaseException catch (e) {
      AppLogger.e('Firestore deleteTask failed', error: e);
      throw RemoteException(e.message ?? 'Firestore error');
    }
  }
}
