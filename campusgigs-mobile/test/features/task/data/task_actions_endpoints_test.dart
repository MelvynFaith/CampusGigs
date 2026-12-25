import 'package:campusgigs_mobile/core/network/dio_client.dart';
import 'package:campusgigs_mobile/features/bid/data/datasources/bid_remote_datasource.dart';
import 'package:campusgigs_mobile/features/bid/domain/repositories/bid_repository.dart';
import 'package:campusgigs_mobile/features/task/data/datasources/task_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/network/fakes.dart';

/// Guards the paths and methods against drifting from the backend controllers.
void main() {
  test('task actions call the endpoints the backend offers', () async {
    final api = FakeAdapter(
      (_) async => jsonBody(200, '{"data":{"id":"contract-1"}}'),
    );
    final client = DioClient.testing(Dio()..httpClientAdapter = api);
    final tasks = TaskRemoteDataSourceImpl(client);
    final bids = BidRemoteDataSourceImpl(client);

    await tasks.selectBid(taskId: 't', bidId: 'b');
    await tasks.cancelTask('t');
    expect(await tasks.getContractId('t'), 'contract-1');
    await bids.updateBid(
      'b',
      const SubmitBidParams(
        taskId: 't',
        amount: 10,
        estimatedDays: 2,
        proposal: 'p',
      ),
    );

    expect(api.requests.map((r) => '${r.method} ${r.path}'), [
      'POST /api/v1/tasks/t/select-bid',
      'PUT /api/v1/tasks/t/cancel',
      'GET /api/v1/tasks/t/contract',
      'PUT /api/v1/tasks/t/bids/b',
    ]);
  });
}
