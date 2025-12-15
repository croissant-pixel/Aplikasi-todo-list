import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mocktail/mocktail.dart';

import 'package:rest_api_demo/api/task_api.dart';
import 'package:rest_api_demo/local/task_local_db.dart';
import 'package:rest_api_demo/providers/task_provider.dart';
import 'package:rest_api_demo/screens/login_screen.dart';

class MockTaskApiService extends Mock implements TaskApiService {}

class MockTaskLocalDb extends Mock implements TaskLocalDb {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LoginScreen Widget Test', () {
    late MockTaskApiService mockApi;
    late MockTaskLocalDb mockLocalDb;

    setUp(() {
      mockApi = MockTaskApiService();
      mockLocalDb = MockTaskLocalDb();

      when(() => mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
    });

    testWidgets('LoginScreen renders correctly', (tester) async {
      final provider = TaskProvider(mockApi, mockLocalDb);
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<TaskProvider>(
            create: (_) => TaskProvider(mockApi, mockLocalDb),
            child: LoginScreen(),
          ),
        ),
      );

      // Render OK
      expect(find.byType(LoginScreen), findsOneWidget);

      // UI elements
      expect(find.text('Login'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsOneWidget);
    });
  });
}
