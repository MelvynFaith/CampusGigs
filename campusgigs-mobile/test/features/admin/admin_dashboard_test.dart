import 'dart:async';

import 'package:campusgigs_mobile/core/network/dio_client.dart';
import 'package:campusgigs_mobile/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:campusgigs_mobile/features/admin/domain/entities/admin_items.dart';
import 'package:campusgigs_mobile/features/admin/domain/entities/admin_section.dart';
import 'package:campusgigs_mobile/features/admin/presentation/bloc/admin_dashboard_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/network/fakes.dart';

String _page(List<String> usernames, {bool last = true}) {
  final content = usernames.map((n) => '{"id":"$n","username":"$n"}').join(',');
  return '{"data":{"content":[$content],"last":$last}}';
}

void main() {
  late FakeAdapter api;
  late AdminDashboardCubit cubit;

  void setUpApi(Future<ResponseBody> Function(RequestOptions) respond) {
    api = FakeAdapter(respond);
    cubit = AdminDashboardCubit(
      AdminRepositoryImpl(
        DioClient.testing(Dio()..httpClientAdapter = api),
      ),
    );
  }

  List<String> names() => cubit.state
      .section(AdminSection.users)
      .items
      .cast<AdminUserItem>()
      .map((user) => user.username)
      .toList();

  tearDown(() => cubit.close());

  test('loads pages until the last one', () async {
    setUpApi((request) async {
      final page = request.queryParameters['page'] as int;
      return jsonBody(200, _page(['user$page'], last: page == 1));
    });

    await cubit.loadSection(AdminSection.users, refresh: true);
    await cubit.loadSection(AdminSection.users);
    await cubit.loadSection(AdminSection.users);

    expect(names(), ['user0', 'user1']);
    expect(api.requests, hasLength(2));
  });

  test('ignores a slow answer to an older search', () async {
    final slow = Completer<ResponseBody>();
    setUpApi((request) async {
      return request.queryParameters['search'] == 'a'
          ? await slow.future
          : jsonBody(200, _page(['abc']));
    });

    cubit.searchChanged(AdminSection.users, 'a');
    cubit.searchChanged(AdminSection.users, 'abc');
    await pumpEventQueue();
    slow.complete(jsonBody(200, _page(['a'])));
    await pumpEventQueue();

    expect(names(), ['abc']);
    expect(cubit.state.section(AdminSection.users).search, 'abc');
  });

  test('sends filters and actions to the right endpoints', () async {
    setUpApi((_) async => jsonBody(200, _page([])));

    cubit.filterChanged(AdminSection.contracts, 'OVERDUE');
    cubit.filterChanged(AdminSection.auditLogs, 'TASK');
    await pumpEventQueue();
    await cubit.deactivateUser('u');

    expect(api.requests[0].path, '/api/v1/admin/contracts');
    expect(api.requests[0].queryParameters['overdue'], true);
    expect(api.requests[1].path, '/api/v1/admin/audit-logs');
    expect(api.requests[1].queryParameters['entityType'], 'TASK');
    expect(api.requests[2].method, 'PUT');
    expect(api.requests[2].path, '/api/v1/admin/users/u/deactivate');
    expect(cubit.state.message, 'Action completed');
  });
}
