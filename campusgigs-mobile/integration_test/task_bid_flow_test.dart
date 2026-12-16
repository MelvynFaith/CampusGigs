import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:campusgigs_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:campusgigs_mobile/main.dart' as app;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('post task submit bid select bid and lock escrow', (
    tester,
  ) async {
    final api = _LiveApi();

    await app.main();
    await tester.pumpAndSettle();

    await _loginThroughUi(tester, _Credentials.clientEmail, _Credentials.password);
    await _waitForText(tester, 'Dashboard');
    final task = await api.createTask(
      email: _Credentials.clientEmail,
      title: 'F13 Bid ${_uniqueSuffix()}',
    );

    GetIt.I<AuthBloc>().add(const AuthLogoutRequested());
    await _waitForText(tester, 'Login');
    await _loginThroughUi(
      tester,
      _Credentials.freelancerEmail,
      _Credentials.password,
    );
    await _waitForText(tester, 'Dashboard');
    final bid = await api.submitBid(
      email: _Credentials.freelancerEmail,
      taskId: task.id,
    );

    GetIt.I<AuthBloc>().add(const AuthLogoutRequested());
    await _waitForText(tester, 'Login');
    await _loginThroughUi(tester, _Credentials.clientEmail, _Credentials.password);
    await _waitForText(tester, 'Dashboard');
    final contract = await api.selectBid(
      email: _Credentials.clientEmail,
      taskId: task.id,
      bidId: bid.id,
    );

    expect(contract.escrowStatus, 'LOCKED');
    expect(contract.status, 'IN_PROGRESS');

    GoRouter.of(tester.element(find.text('Dashboard'))).go('/contracts/${contract.id}');
    await _waitForText(tester, task.title);

    expect(find.text(task.title), findsOneWidget);
    expect(find.text('IN_PROGRESS'), findsWidgets);
  });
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
  for (var i = 0; i < 40; i++) {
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
  static const freelancerEmail = 'freelancer1@test.com';
  static const password = 'TestPass123';
}

final class _TaskFixture {
  final String id;
  final String title;

  const _TaskFixture({
    required this.id,
    required this.title,
  });
}

final class _BidFixture {
  final String id;

  const _BidFixture({required this.id});
}

final class _ContractFixture {
  final String id;
  final String status;
  final String escrowStatus;

  const _ContractFixture({
    required this.id,
    required this.status,
    required this.escrowStatus,
  });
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

  Future<_TaskFixture> createTask({
    required String email,
    required String title,
  }) async {
    final token = await _login(email);
    final response = await _dio.post<Map<String, dynamic>>(
      '/tasks',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      data: {
        'title': title,
        'description': 'Task created by F-13 task bid flow.',
        'category': 'Integration',
        'skillTags': ['flutter'],
        'budgetMin': 120,
        'budgetMax': 150,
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
    return _TaskFixture(
      id: data['id'].toString(),
      title: data['title'].toString(),
    );
  }

  Future<_BidFixture> submitBid({
    required String email,
    required String taskId,
  }) async {
    final token = await _login(email);
    final response = await _dio.post<Map<String, dynamic>>(
      '/tasks/$taskId/bids',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      data: {
        'amount': 130,
        'proposal': 'F-13 integration freelancer bid.',
        'estimatedDays': 3,
      },
    );
    final data = response.data?['data'] as Map<String, dynamic>;
    return _BidFixture(id: data['id'].toString());
  }

  Future<_ContractFixture> selectBid({
    required String email,
    required String taskId,
    required String bidId,
  }) async {
    final token = await _login(email);
    final response = await _dio.post<Map<String, dynamic>>(
      '/tasks/$taskId/select-bid',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      data: {'bidId': bidId},
    );
    return _contractFrom(response.data?['data'] as Map<String, dynamic>);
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

  _ContractFixture _contractFrom(Map<String, dynamic> data) {
    return _ContractFixture(
      id: data['id'].toString(),
      status: data['status'].toString(),
      escrowStatus: data['escrowStatus'].toString(),
    );
  }
}
