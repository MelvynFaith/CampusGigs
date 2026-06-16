import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/get_contract_usecase.dart';
import 'package:campusgigs_mobile/features/contract/domain/entities/contract_entity.dart';
import 'package:campusgigs_mobile/features/contract/domain/repositories/contract_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockContractRepository extends Mock
    implements ContractRepository {}

void main() {
  group('GetContractUseCase', () {
    late _MockContractRepository repository;
    late GetContractUseCase useCase;

    setUp(() {
      repository = _MockContractRepository();
      useCase = GetContractUseCase(repository);
    });

    test('call_whenRepositorySucceeds_thenReturnsContract', () async {
      final contract = _contract();
      when(() => repository.getContract('contract-1'))
          .thenAnswer((_) async => right(contract));

      final result = await useCase('contract-1');

      expect(result, right<Failure, ContractEntity>(contract));
    });

    test('call_whenRepositoryFails_thenReturnsFailure', () async {
      const failure = NotFoundFailure('Missing contract');
      when(() => repository.getContract('missing'))
          .thenAnswer((_) async => left(failure));

      final result = await useCase('missing');

      expect(result, left<Failure, ContractEntity>(failure));
    });
  });
}

ContractEntity _contract() {
  return const ContractEntity(
    id: 'contract-1',
    taskId: 'task-1',
    title: 'Build app',
    clientId: 'client-1',
    freelancerId: 'freelancer-1',
    escrowTotal: 1000,
    escrowReleased: 250,
    status: ContractStatus.active,
    isMilestoneBased: false,
    remainingRevisions: 2,
    milestones: [],
  );
}
