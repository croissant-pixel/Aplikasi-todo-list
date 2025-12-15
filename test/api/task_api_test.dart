import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rest_api_demo/api/task_api.dart';
import 'package:rest_api_demo/models/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TaskApiService', () {
    test('Login success returns data and saves session', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');

        return http.Response(
          jsonEncode({
            'access_token': 'fake-token',
            'user': {'id': 1, 'email': 'test@email.com'},
          }),
          200,
        );
      });

      final api = TaskApiService(client: mockClient);

      final result = await api.login('test@email.com', 'password');

      expect(result, isNotNull);
      expect(result!['access_token'], 'fake-token');
    });

    test('Load session returns saved session', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', 'token');
      await prefs.setString('user_id', '1');
      await prefs.setString('user_email', 'test@email.com');

      final api = TaskApiService(
        client: MockClient((_) async {
          return http.Response('', 200);
        }),
      );

      final session = await api.loadSession();

      expect(session, isNotNull);
      expect(session!['email'], 'test@email.com');
    });

    test('Get tasks returns list of Task', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'title': 'Test Task',
              'description': 'Desc',
              'completed': false,
              'user_id': '1',
              'created_at': '2024-01-01T00:00:00Z',
            },
          ]),
          200,
        );
      });

      final api = TaskApiService(client: mockClient);

      final tasks = await api.getTasks();

      expect(tasks, isA<List<Task>>());
      expect(tasks.length, 1);
      expect(tasks.first.title, 'Test Task');
    });

    test('Create task returns Task when success', () async {
      final task = Task(title: 'New Task', description: 'Desc', userId: '1');

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode([
            {
              'id': 10,
              'title': 'New Task',
              'description': 'Desc',
              'completed': false,
              'user_id': '1',
              'created_at': '2024-01-01T00:00:00Z',
            },
          ]),
          201,
        );
      });

      final api = TaskApiService(client: mockClient);

      final result = await api.createTask(task);

      expect(result, isNotNull);
      expect(result!.serverId, 10);
    });

    test('Delete task returns true when success', () async {
      final mockClient = MockClient((request) async {
        return http.Response('', 204);
      });

      final api = TaskApiService(client: mockClient);

      final result = await api.deleteTask(1);

      expect(result, true);
    });
  });
}
