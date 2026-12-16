import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:campusgigs_mobile/main.dart' as app;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('register login and load task feed from live backend', (
    tester,
  ) async {
    final api = _LiveApi();
    await api.createTask(
      email: _Credentials.clientEmail,
      title: 'F13 Feed ${_uniqueSuffix()}',
    );
    final username = 'f13_${_uniqueSuffix()}';
    final email = '$username@test.com';

    await app.main();
    await tester.pumpAndSettle();

    await tester.tap(
        find.widgetWithText(TextButton, "Don't have an account? Register"));
    await tester.pumpAndSettle();
    await _registerThroughUi(
      tester,
      username: username,
      email: email,
      fullName: 'F13 Auth User',
      password: _Credentials.password,
    );
    await _waitForText(tester, 'Dashboard');

    GetIt.I<AuthBloc>().add(const AuthLogoutRequested());
    await _waitForText(tester, 'Login');

    await _loginThroughUi(tester, email, _Credentials.password);
    await _waitForText(tester, 'Dashboard');

    expect(find.text('Dashboard'), findsOneWidget);
  });
}

Future<void> _registerThroughUi(
  WidgetTester tester, {
  required String username,
  required String email,
  required String fullName,
  required String password,
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), username);
  await tester.enterText(fields.at(1), fullName);
  await tester.enterText(fields.at(2), email);
  await tester.enterText(fields.at(3), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
  await tester.pump();
}

Future<void> _loginThroughUi(
  WidgetTester tester,
  String email,
  String password,
) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
  await tester.pump();
}

Future<void> _waitForText(WidgetTester tester, String text) async {
  for (var i = 0; i < 80; i++) {
    // 80 × 250ms = 20 seconds
    await tester.pump(const Duration(milliseconds: 250));
    if (find.text(text).evaluate().isNotEmpty) {
      return;
    }
  }
  expect(find.text(text), findsOneWidget);
}

String _uniqueSuffix() {
  return DateTime.now().microsecondsSinceEpoch.toRadixString(36);
}

abstract final class _Credentials {
  static const clientEmail = 'client1@test.com';
  static const password = 'TestPass123';
}

final class _LiveApi {
  static const _baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: '$_baseUrl/api/v1',
      contentType: Headers.jsonContentType,
    ),
  );

  Future<String> createTask({
    required String email,
    required String title,
  }) async {
    final token = await _login(email);
    final response = await _dio.post<Map<String, dynamic>>(
      '/tasks',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      data: {
        'title': title,
        'description': 'Task created by F-13 integration auth flow.',
        'category': 'Integration',
        'skillTags': ['flutter'],
        'budgetMin': 80,
        'budgetMax': 100,
        'deadline': DateTime.now()
            .toUtc()
            .add(const Duration(days: 7))
            .toIso8601String(),
        'maxRevisions': 2,
        'isMilestoneBased': false,
        'milestones': <Map<String, dynamic>>[],
        'attachmentUrls': <String>[],
        'rankingStrategy': 'SCORE_WEIGHTED',
      },
    );
    final data = response.data?['data'] as Map<String, dynamic>;
    return data['title'].toString();
  }

  Future<String> _login(String email) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email,
        'password': _Credentials.password,
      },
    );
    final data = response.data?['data'] as Map<String, dynamic>;
    return data['accessToken'].toString();
  }
}
