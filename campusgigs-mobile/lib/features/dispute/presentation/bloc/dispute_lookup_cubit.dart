import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/dispute_repository.dart';

sealed class DisputeLookupState {
  const DisputeLookupState();
}

final class DisputeLookupIdle extends DisputeLookupState {
  const DisputeLookupIdle();
}

final class DisputeLookupLoading extends DisputeLookupState {
  const DisputeLookupLoading();
}

final class DisputeLookupSuccess extends DisputeLookupState {
  final String disputeId;
  final bool forAdmin;

  const DisputeLookupSuccess(this.disputeId, {required this.forAdmin});
}

final class DisputeLookupFailure extends DisputeLookupState {
  final Failure failure;

  const DisputeLookupFailure(this.failure);
}

/// Finds the dispute that belongs to a contract, to open its page.
final class DisputeLookupCubit extends Cubit<DisputeLookupState> {
  final DisputeRepository repository;

  DisputeLookupCubit(this.repository) : super(const DisputeLookupIdle());

  Future<void> find(String contractId, {bool forAdmin = false}) async {
    emit(const DisputeLookupLoading());
    final result = await repository.getDisputeForContract(contractId);
    if (!isClosed) {
      emit(
        result.fold(
          DisputeLookupFailure.new,
          (dispute) => DisputeLookupSuccess(dispute.id, forAdmin: forAdmin),
        ),
      );
    }
  }
}
