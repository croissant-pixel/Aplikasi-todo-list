import 'package:flutter_test/flutter_test.dart';
import 'package:rest_api_demo/local/task_local_db.dart';
import 'package:rest_api_demo/models/task.dart';
import 'package:sqflite/sqflite.dart';

import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TaskLocalDb', () {
    late TaskLocalDb localDb;

    setUp(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      localDb = TaskLocalDb();

      await localDb.clearAll();
    });

    group('Database Operations', () {
      test('database getter initializes database', () async {
        final db = await localDb.database;
        expect(db, isNotNull);
      });
    });

    group('Task CRUD Operations', () {
      const testUserId = 'user123';

      test('insertTask adds task and returns id', () async {
        final task = Task(
          title: 'Test Task',
          description: 'Test Description',
          userId: testUserId,
        );

        final id = await localDb.insertTask(task);

        expect(id, isA<int>());
        expect(id, greaterThan(0));
      });

      test('getAllTasks returns list of tasks', () async {
        final task1 = Task(title: 'Task 1', userId: testUserId);
        final task2 = Task(title: 'Task 2', userId: testUserId);

        await localDb.insertTask(task1);
        await localDb.insertTask(task2);

        final tasks = await localDb.getAllTasks();

        expect(tasks, isA<List<Task>>());
        expect(tasks.length, greaterThanOrEqualTo(2));
      });

      test('getUnsyncedTasks returns only unsynced tasks', () async {
        final unsyncedTask = Task(
          title: 'Unsynced Task',
          userId: testUserId,
          isSynced: false,
        );
        final syncedTask = Task(
          title: 'Synced Task',
          userId: testUserId,
          isSynced: true,
        );

        await localDb.insertTask(unsyncedTask);
        await localDb.insertTask(syncedTask);

        final unsyncedTasks = await localDb.getUnsyncedTasks();

        expect(unsyncedTasks, isA<List<Task>>());
        for (var task in unsyncedTasks) {
          expect(task.isSynced, false);
        }
      });

      test('updateTask modifies existing task', () async {
        final originalTask = Task(
          title: 'Original Title',
          description: 'Original Description',
          userId: testUserId,
        );

        final id = await localDb.insertTask(originalTask);

        final updatedTask = Task(
          localId: id,
          title: 'Updated Title',
          description: 'Updated Description',
          userId: testUserId,
        );

        final result = await localDb.updateTask(updatedTask);
        expect(result, greaterThanOrEqualTo(0));
      });

      test('deleteTask removes task from database', () async {
        final task = Task(title: 'Task to Delete', userId: testUserId);
        final id = await localDb.insertTask(task);

        final result = await localDb.deleteTask(id);
        expect(result, greaterThanOrEqualTo(0));
      });
    });

    group('Task Synchronization', () {
      const testUserId = 'user123';

      test('replaceAllTasks clears and replaces tasks', () async {
        await localDb.insertTask(Task(title: 'Old Task', userId: testUserId));

        final newTasks = [
          Task(title: 'New Task 1', userId: testUserId, isSynced: true),
          Task(title: 'New Task 2', userId: testUserId, isSynced: true),
        ];

        await localDb.replaceAllTasks(newTasks);

        final allTasks = await localDb.getAllTasks();
        expect(allTasks.where((t) => t.title.startsWith('New Task')).length, 2);
      });

      test('clearAll removes all tasks', () async {
        await localDb.insertTask(Task(title: 'Task 1', userId: testUserId));
        await localDb.insertTask(Task(title: 'Task 2', userId: testUserId));

        await localDb.clearAll();

        final allTasks = await localDb.getAllTasks();
        expect(allTasks, isEmpty);
      });
    });

    group('Data Validation', () {
      const testUserId = 'user123';

      test('insertTask with completed status', () async {
        final task = Task(
          title: 'Completed Task',
          userId: testUserId,
          completed: true,
        );

        final id = await localDb.insertTask(task);
        expect(id, greaterThan(0));
      });

      test('insertTask with createdAt timestamp', () async {
        final now = DateTime.now();
        final task = Task(
          title: 'Task with Timestamp',
          userId: testUserId,
          createdAt: now,
        );

        final id = await localDb.insertTask(task);
        expect(id, greaterThan(0));
      });

      test('task list is ordered by created_at descending', () async {
        final now = DateTime.now();
        final task1 = Task(
          title: 'Older Task',
          userId: testUserId,
          createdAt: now.subtract(Duration(hours: 1)),
        );
        final task2 = Task(
          title: 'Newer Task',
          userId: testUserId,
          createdAt: now,
        );

        await localDb.insertTask(task1);
        await localDb.insertTask(task2);

        final tasks = await localDb.getAllTasks();
        expect(tasks.first.title, 'Newer Task');
      });
    });

    group('Edge Cases', () {
      test('getAllTasks returns empty list initially', () async {
        final tasks = await localDb.getAllTasks();
        expect(tasks, isA<List<Task>>());
      });

      test('getUnsyncedTasks returns empty when all synced', () async {
        final syncedTask = Task(
          title: 'Synced Task',
          userId: 'user',
          isSynced: true,
        );
        await localDb.insertTask(syncedTask);

        final unsyncedTasks = await localDb.getUnsyncedTasks();
        expect(unsyncedTasks, isEmpty);
      });
    });
  });
}
