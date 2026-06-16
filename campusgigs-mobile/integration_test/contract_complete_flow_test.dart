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

  testWidgets('deliver work accept delivery and complete contract', (
    tester,
  ) async {
    final api = _LiveApi();
    final fixture = await api.createActiveContract(
      title: 'F13 Complete ${_uniqueSuffix()}',
    );

    await app.main();
    await tester.pumpAndSettle();

    await _loginThroughUi(
      tester,
      _Credentials.freelancerEmail,
      _Credentials.password,
    );
    await _waitForText(tester, 'Dashboard');
    GoRouter.of(tester.element(find.text('Dashboard'))).go(
      '/contracts/${fixture.contractId}',
    );
    await _waitForText(tester, fixture.title);
    expect(find.text('IN_PROGRESS'), findsWidgets);

    final delivered = await api.markDelivered(
      email: _Credentials.freelancerEmail,
      contractId: fixture.contractId,
    );
    expect(delivered.status, 'PENDING_REVIEW');

    GetIt.I<AuthBloc>().add(const AuthLogoutRequested());
    await _waitForText(tester, 'Login');
    await _loginThroughUi(tester, _Credentials.clientEmail, _Credentials.password);
    await _waitForText(tester, 'Dashboard');

    final completed = await api.acceptDelivery(
      email: _Credentials.clientEmail,
      contractId: fixture.contractId,
    );
    expect(completed.status, 'COMPLETED');

    GoRouter.of(tester.element(find.text('Dashboard'))).go(
      '/contracts/${fixture.contractId}',
    );
    await _waitForText(tester, fixture.title);

    expect(find.text(fixture.title), findsOneWidget);
    await _waitForText(tester, 'COMPLETED');
    expect(find.text('COMPLETED'), findsWidgets);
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
  static const clientEmail = 'client2@test.com';
  static const freelancerEmail = 'freelancer2@test.com';
  static const password = 'TestPass123';
}

final class _ContractSetup {
  final String contractId;
  final String title;

  const _ContractSetup({
    required this.contractId,
    required this.title,
  });
}

final class _ContractState {
  final String status;

  const _ContractState({required this.status});
}

final class _LiveApi {
  static const _baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://202.46.28.170',
  );

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: '$_baseUrl/api/v1',
      contentType: Headers.jsonContentType,
    ),
  );

  Future<_ContractSetup> createActiveContract({
    required String title,
  }) async {
    final clientToken = await _login(_Credentials.clientEmail);
    final freelancerToken = await _login(_Credentials.freelancerEmail);
    final taskResponse = await _dio.post<Map<String, dynamic>>(
      '/tasks',
      options: Options(headers: {'Authorization': 'Bearer $clientToken'}),
      data: {
        'title': title,
        'description': 'Task created by F-13 contract completion flow.',
        'category': 'Integration',
        'skillTags': ['flutter'],
        'budgetMin': 180,
        'budgetMax': 200,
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
    final taskData = taskResponse.data?['data'] as Map<String, dynamic>;
    final taskId = taskData['id'].toString();

    final bidResponse = await _dio.post<Map<String, dynamic>>(
      '/tasks/$taskId/bids',
      options: Options(headers: {'Authorization': 'Bearer $freelancerToken'}),
      data: {
        'amount': 190,
        'proposal': 'F-13 completion flow bid.',
        'estimatedDays': 2,
      },
    );
    final bidData = bidResponse.data?['data'] as Map<String, dynamic>;

    final contractResponse = await _dio.post<Map<String, dynamic>>(
      '/tasks/$taskId/select-bid',
      options: Options(headers: {'Authorization': 'Bearer $clientToken'}),
      data: {'bidId': bidData['id'].toString()},
    );
    final contractData = contractResponse.data?['data'] as Map<String, dynamic>;
    return _ContractSetup(
      contractId: contractData['id'].toString(),
      title: title,
    );
  }

  Future<_ContractState> markDelivered({
    required String email,
    required String contractId,
  }) async {
    final token = await _login(email);
    final response = await _dio.put<Map<String, dynamic>>(
      '/contracts/$contractId/deliver',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      data: {
        'deliveryNotes': 'F-13 delivery submitted.',
        'attachmentUrls': <String>[],
      },
    );
    final data = response.data?['data'] as Map<String, dynamic>;
    return _ContractState(status: data['status'].toString());
  }

  Future<_ContractState> acceptDelivery({
    required String email,
    required String contractId,
  }) async {
    final token = await _login(email);
    final response = await _dio.put<Map<String, dynamic>>(
      '/contracts/$contractId/accept',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final data = response.data?['data'] as Map<String, dynamic>;
    return _ContractState(status: data['status'].toString());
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
