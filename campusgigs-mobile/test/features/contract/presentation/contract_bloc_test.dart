import 'package:campusgigs_mobile/core/error/failures.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/accept_delivery_usecase.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/accept_milestone_usecase.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/get_contract_usecase.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/mark_delivered_usecase.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/request_revision_usecase.dart';
import 'package:campusgigs_mobile/features/contract/domain/entities/contract_entity.dart';
import 'package:campusgigs_mobile/features/contract/domain/repositories/contract_repository.dart';
import 'package:campusgigs_mobile/features/contract/presentation/bloc/contract_bloc.dart';
import 'package:campusgigs_mobile/features/contract/presentation/bloc/contract_event.dart';
import 'package:campusgigs_mobile/features/contract/presentation/bloc/contract_state.dart';
import 'package:campusgigs_mobile/features/contract/application/usecases/deliver_milestone_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockContractRepository extends Mock
    implements ContractRepository {}

void main() {
  group('ContractBloc', () {
    late _MockContractRepository repository;
    late ContractBloc bloc;

    setUp(() {
      repository = _MockContractRepository();
      bloc = ContractBloc(
        getContractUseCase: GetContractUseCase(repository),
        markDeliveredUseCase: MarkDeliveredUseCase(repository),
        acceptDeliveryUseCase: AcceptDeliveryUseCase(repository),
        requestRevisionUseCase: RequestRevisionUseCase(repository),
        acceptMilestoneUseCase: AcceptMilestoneUseCase(repository),
        deliverMilestoneUseCase: DeliverMilestoneUseCase(repository),
      );
    });

    tearDown(() => bloc.close());

    test('loadContract_whenSuccessful_thenEmitsSuccess', () async {
      final contract = _contract(status: ContractStatus.active);
      when(() => repository.getContract('contract-1'))
          .thenAnswer((_) async => right(contract));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([const ContractLoading(), ContractSuccess(contract)]),
      );

      bloc.add(const ContractLoadRequested('contract-1'));

      await states;
    });

    test('markDelivered_whenFailure_thenEmitsFailure', () async {
      const failure = NetworkFailure('offline');
      when(
        () => repository.markDelivered(
          'contract-1',
          notes: null,
          files: const [],
        ),
      ).thenAnswer((_) async => left(failure));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([const ContractLoading(), const ContractFailure(failure)]),
      );

      bloc.add(const ContractMarkDeliveredRequested('contract-1'));

      await states;
    });
  });
}

ContractEntity _contract({required ContractStatus status}) {
  return ContractEntity(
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
