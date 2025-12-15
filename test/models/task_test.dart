import 'package:flutter_test/flutter_test.dart';
import 'package:rest_api_demo/models/task.dart';

void main() {
  group('Task Model', () {
    test('Task creation with all parameters', () {
      // Arrange
      final now = DateTime.now();

      // Act
      final task = Task(
        localId: 1,
        serverId: 100,
        title: 'Test Task',
        description: 'Test Description',
        completed: false,
        userId: 'user123',
        createdAt: now,
        isSynced: true,
      );

      // Assert
      expect(task.localId, 1);
      expect(task.serverId, 100);
      expect(task.title, 'Test Task');
      expect(task.description, 'Test Description');
      expect(task.completed, false);
      expect(task.userId, 'user123');
      expect(task.createdAt, now);
      expect(task.isSynced, true);
    });

    test('Task creation with default parameters', () {
      // Act
      final task = Task(title: 'Simple Task', userId: 'user123');

      // Assert
      expect(task.localId, isNull);
      expect(task.serverId, isNull);
      expect(task.title, 'Simple Task');
      expect(task.description, '');
      expect(task.completed, false);
      expect(task.userId, 'user123');
      expect(task.isSynced, false);
    });

    group('toJson', () {
      test('toJson includes required fields', () {
        // Arrange
        final task = Task(
          title: 'Test Task',
          description: 'Test Desc',
          userId: 'user123',
        );

        // Act
        final json = task.toJson();

        // Assert
        expect(json['title'], 'Test Task');
        expect(json['description'], 'Test Desc');
        expect(json['completed'], false);
        expect(json['user_id'], 'user123');
      });

      test('toJson includes serverId for update operation', () {
        // Arrange
        final task = Task(serverId: 1, title: 'Test Task', userId: 'user123');

        // Act
        final json = task.toJson();

        // Assert
        expect(json['id'], 1);
      });

      test('toJson excludes serverId for create operation', () {
        // Arrange
        final task = Task(title: 'Test Task', userId: 'user123');

        // Act
        final json = task.toJson();

        // Assert
        expect(json.containsKey('id'), false);
      });

      test('toJson formats createdAt as ISO8601 string', () {
        // Arrange
        final now = DateTime(2024, 1, 15, 10, 30, 45);
        final task = Task(
          title: 'Test Task',
          userId: 'user123',
          createdAt: now,
        );

        // Act
        final json = task.toJson();

        // Assert
        expect(json['created_at'], '2024-01-15T10:30:45.000');
      });
    });

    group('fromJson', () {
      test('fromJson creates Task from JSON response', () {
        // Arrange
        final json = {
          'id': 1,
          'title': 'API Task',
          'description': 'From API',
          'completed': true,
          'user_id': 'user456',
          'created_at': '2024-01-15T10:30:45.000Z',
        };

        // Act
        final task = Task.fromJson(json);

        // Assert
        expect(task.serverId, 1);
        expect(task.title, 'API Task');
        expect(task.description, 'From API');
        expect(task.completed, true);
        expect(task.userId, 'user456');
        expect(task.isSynced, true);
      });

      test('fromJson handles missing fields with defaults', () {
        // Arrange
        final json = {'title': 'Minimal Task'};

        // Act
        final task = Task.fromJson(json);

        // Assert
        expect(task.title, 'Minimal Task');
        expect(task.description, '');
        expect(task.completed, false);
        expect(task.userId, '');
      });

      test('fromJson parses createdAt correctly', () {
        // Arrange
        final json = {
          'id': 1,
          'title': 'Task',
          'created_at': '2024-01-15T10:30:45.000Z',
        };

        // Act
        final task = Task.fromJson(json);

        // Assert
        expect(task.createdAt, isNotNull);
        expect(task.createdAt!.year, 2024);
        expect(task.createdAt!.month, 1);
        expect(task.createdAt!.day, 15);
      });
    });

    group('toMap', () {
      test('toMap includes all fields for SQLite storage', () {
        // Arrange
        final now = DateTime.now();
        final task = Task(
          localId: 1,
          serverId: 100,
          title: 'DB Task',
          description: 'For SQLite',
          completed: true,
          userId: 'user789',
          createdAt: now,
          isSynced: true,
        );

        // Act
        final map = task.toMap();

        // Assert
        expect(map['local_id'], 1);
        expect(map['server_id'], 100);
        expect(map['title'], 'DB Task');
        expect(map['description'], 'For SQLite');
        expect(map['completed'], 1); // true as 1
        expect(map['user_id'], 'user789');
        expect(map['is_synced'], 1); // true as 1
      });

      test('toMap converts boolean to integer (completed)', () {
        // Arrange
        final task = Task(title: 'Task', userId: 'user', completed: false);

        // Act
        final map = task.toMap();

        // Assert
        expect(map['completed'], 0);
      });

      test('toMap converts boolean to integer (isSynced)', () {
        // Arrange
        final task = Task(title: 'Task', userId: 'user', isSynced: false);

        // Act
        final map = task.toMap();

        // Assert
        expect(map['is_synced'], 0);
      });
    });

    group('fromMap', () {
      test('fromMap creates Task from SQLite map', () {
        // Arrange
        final map = {
          'local_id': 5,
          'server_id': 200,
          'title': 'Local Task',
          'description': 'From Database',
          'completed': 1,
          'user_id': 'user999',
          'created_at': '2024-01-15T10:30:45.000',
          'is_synced': 0,
        };

        // Act
        final task = Task.fromMap(map);

        // Assert
        expect(task.localId, 5);
        expect(task.serverId, 200);
        expect(task.title, 'Local Task');
        expect(task.description, 'From Database');
        expect(task.completed, true); // 1 as true
        expect(task.userId, 'user999');
        expect(task.isSynced, false); // 0 as false
      });

      test('fromMap handles null values', () {
        // Arrange
        final map = {'title': 'Minimal DB Task', 'user_id': 'user'};

        // Act
        final task = Task.fromMap(map);

        // Assert
        expect(task.localId, isNull);
        expect(task.serverId, isNull);
        expect(task.createdAt, isNull);
      });
    });

    group('Task Synchronization', () {
      test('New local task is not synced', () {
        // Arrange & Act
        final task = Task(title: 'New Task', userId: 'user');

        // Assert
        expect(task.isSynced, false);
      });

      test('Task from API is synced', () {
        // Arrange
        final json = {'id': 1, 'title': 'API Task'};

        // Act
        final task = Task.fromJson(json);

        // Assert
        expect(task.isSynced, true);
      });

      test('Task from local DB maintains sync status', () {
        // Arrange
        final map = {'title': 'DB Task', 'is_synced': 1};

        // Act
        final task = Task.fromMap(map);

        // Assert
        expect(task.isSynced, true);
      });
    });
  });
}
