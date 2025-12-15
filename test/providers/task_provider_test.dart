import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:rest_api_demo/api/task_api.dart';
import 'package:rest_api_demo/local/task_local_db.dart';
import 'package:rest_api_demo/models/task.dart';
import 'package:rest_api_demo/providers/task_provider.dart';

class MockTaskApiService extends Mock implements TaskApiService {}

class MockTaskLocalDb extends Mock implements TaskLocalDb {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Task(title: 'fallback', userId: 'fallback'));
  });

  group('TaskProvider', () {
    late MockTaskApiService mockApi;
    late MockTaskLocalDb mockLocalDb;
    late TaskProvider provider;

    setUp(() {
      mockApi = MockTaskApiService();
      mockLocalDb = MockTaskLocalDb();
      provider = TaskProvider(mockApi, mockLocalDb);
      when(() => mockLocalDb.clearAll())
    .thenAnswer((_) async {});
    });

    // =========================================================
    // AUTHENTICATION
    // =========================================================

    group('Authentication', () {
      test('checkSession authenticates when session exists', () async {
        when(() => mockApi.loadSession()).thenAnswer(
          (_) async => {
            'token': 'token123',
            'userId': 'user123',
            'email': 'test@example.com',
          },
        );

        when(() => mockLocalDb.getAllTasks()).thenAnswer((_) async => []);

        await provider.checkSession();

        expect(provider.isAuthenticated, true);
        expect(provider.userId, 'user123');
        expect(provider.email, 'test@example.com');
      });

      test('checkSession does nothing when no session', () async {
        when(() => mockApi.loadSession()).thenAnswer((_) async => null);

        await provider.checkSession();

        expect(provider.isAuthenticated, false);
      });

      test('login success updates authentication state', () async {
        const email = 'test@example.com';
        const password = 'password123';

        when(() => mockApi.login(email, password)).thenAnswer(
          (_) async => {
            'access_token': 'token123',
            'user': {'id': 'user123', 'email': email},
          },
        );

        when(() => mockLocalDb.getAllTasks()).thenAnswer((_) async => []);

        final result = await provider.login(email, password);

        expect(result, true);
        expect(provider.isAuthenticated, true);
        expect(provider.userId, 'user123');
        expect(provider.email, email);
      });

      test('login failure sets error message', () async {
        when(() => mockApi.login(any(), any())).thenAnswer((_) async => null);

        final result = await provider.login('x@test.com', 'wrong');

        expect(result, false);
        expect(provider.isAuthenticated, false);
        expect(provider.errorMessage, isNotNull);
      });

      test('register success authenticates user', () async {
        const email = 'new@test.com';
        const password = 'password';

        when(() => mockApi.register(email, password)).thenAnswer(
          (_) async => {
            'access_token': 'token123',
            'user': {'id': 'user123', 'email': email},
          },
        );

        when(() => mockLocalDb.getAllTasks()).thenAnswer((_) async => []);

        final result = await provider.register(email, password);

        expect(result, true);
        expect(provider.isAuthenticated, true);
        expect(provider.email, email);
      });

      test('logout clears authentication state', () async {
        when(() => mockApi.logout()).thenAnswer((_) async {});

        await provider.logout();

        expect(provider.isAuthenticated, false);
        expect(provider.userId, isNull);
        expect(provider.email, isNull);
      });
    });

    // =========================================================
    // TASK OPERATIONS
    // =========================================================

    group('Task Operations', () {
      test('loadTasksOfflineFirst loads local tasks first', () async {
        provider.setAuthForTest('user1', 'test@mail.com');

        final localTasks = [
          Task(
            localId: 1,
            title: 'Local Task',
            userId: 'user1',
            isSynced: false,
          ),
        ];

        when(
          () => mockLocalDb.getAllTasks(),
        ).thenAnswer((_) async => localTasks);
        when(() => mockApi.getTasks()).thenAnswer((_) async => []);

        await provider.loadTasksOfflineFirst();

        expect(provider.tasks.length, 1);
      });


      test('addTask inserts task locally', () async {
        provider.setAuthForTest('user123', 'test@email.com');

        when(() => mockLocalDb.insertTask(any())).thenAnswer((_) async => 1);
        when(() => mockApi.createTask(any())).thenAnswer((_) async => null);
        when(() => mockLocalDb.updateTask(any())).thenAnswer((_) async => 1);

        final result = await provider.addTask('New Task', 'Desc');

        expect(result, true);
        verify(() => mockLocalDb.insertTask(any())).called(1);
      });

      test('toggleTask updates task locally and remotely', () async {
        final task = Task(
          localId: 1,
          serverId: 10,
          title: 'Task',
          completed: false,
          userId: 'user',
          isSynced: true,
        );

        when(() => mockApi.updateTask(any())).thenAnswer((_) async => true);
        when(() => mockLocalDb.updateTask(any())).thenAnswer((_) async => 1);

        await provider.toggleTask(task);

        verify(() => mockLocalDb.updateTask(any())).called(2);
      });

      test('deleteTask removes task locally and remotely', () async {
        final task = Task(
          localId: 1,
          serverId: 10,
          title: 'Delete Task',
          userId: 'user',
        );

        when(() => mockLocalDb.deleteTask(1)).thenAnswer((_) async => 1);
        when(() => mockApi.deleteTask(10)).thenAnswer((_) async => true);

        await provider.deleteTask(task);

        verify(() => mockLocalDb.deleteTask(1)).called(1);
        verify(() => mockApi.deleteTask(10)).called(1);
      });
    });

    // =========================================================
    // STATE & ERROR
    // =========================================================

    group('State & Error Handling', () {
      test('clearError removes error message', () {
        provider.clearError();
        expect(provider.errorMessage, isNull);
      });

      test('unsyncedCount returns integer', () {
        expect(provider.unsyncedCount, isA<int>());
      });

      test('isTaskLoading returns boolean', () {
        expect(provider.isTaskLoading, isA<bool>());
      });

      test('isSyncing returns boolean', () {
        expect(provider.isSyncing, isA<bool>());
      });
    });
  });
}
