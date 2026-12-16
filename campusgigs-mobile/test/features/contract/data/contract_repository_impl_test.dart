import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/contract/data/datasources/contract_local_datasource.dart';
import 'package:campusgigs_mobile/features/contract/data/datasources/contract_remote_datasource.dart';
import 'package:campusgigs_mobile/features/contract/data/models/contract_model.dart';
import 'package:campusgigs_mobile/features/contract/data/repositories/contract_repository_impl.dart';
import 'package:campusgigs_mobile/features/contract/domain/entities/contract_entity.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockContractRemoteDataSource extends Mock
    implements ContractRemoteDataSource {}

final class _MockContractLocalDataSource extends Mock
    implements ContractLocalDataSource {}

void main() {
  group('ContractRepositoryImpl', () {
    late _MockContractRemoteDataSource remoteDataSource;
    late _MockContractLocalDataSource localDataSource;
    late ContractRepositoryImpl repository;

    setUp(() {
      remoteDataSource = _MockContractRemoteDataSource();
      localDataSource = _MockContractLocalDataSource();
      repository = ContractRepositoryImpl(
        remoteDataSource: remoteDataSource,
        localDataSource: localDataSource,
      );
    });

    test('getContract_whenRemoteSucceeds_thenCachesAndReturnsContract', () async {
      final contract = _contractModel(status: ContractStatus.active);
      when(() => remoteDataSource.getContract('contract-1'))
          .thenAnswer((_) async => contract);
      when(() => localDataSource.cacheContract(contract))
          .thenAnswer((_) async {});

      final result = await repository.getContract('contract-1');

      expect(result, right<Failure, ContractEntity>(contract));
      verify(() => localDataSource.cacheContract(contract)).called(1);
    });

    test('getContract_whenRemoteFailsAndCacheExists_thenReturnsCache', () async {
      final cached = _contractModel(status: ContractStatus.active);
      when(() => remoteDataSource.getContract('contract-1')).thenThrow(
        DioException(requestOptions: RequestOptions(path: '/contracts/1')),
      );
      when(() => localDataSource.getContract('contract-1'))
          .thenAnswer((_) async => cached);

      final result = await repository.getContract('contract-1');

      expect(result, right<Failure, ContractEntity>(cached));
    });

    test('markDelivered_whenDioHasMappedFailure_thenReturnsFailure', () async {
      const failure = UnauthorizedFailure('Unauthorized');
      when(
        () => remoteDataSource.markDelivered(
          'contract-1',
          notes: null,
          files: const [],
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/contracts/1/deliver'),
          error: failure,
        ),
      );

      final result = await repository.markDelivered('contract-1');

      expect(result, left<Failure, ContractEntity>(failure));
    });
  });
}

ContractModel _contractModel({required ContractStatus status}) {
  return ContractModel(
    id: 'contract-1',
    taskId: 'task-1',
    title: 'Build app',
    clientId: 'client-1',
    freelancerId: 'freelancer-1',
    escrowTotal: 1000,
    escrowReleased: 250,
    status: status,
    isMilestoneBased: false,
    remainingRevisions: 2,
    milestones: const [],
  );
}
