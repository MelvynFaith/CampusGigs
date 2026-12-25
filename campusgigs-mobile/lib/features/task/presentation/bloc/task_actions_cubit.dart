import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../bid/domain/repositories/bid_repository.dart';
import '../../domain/repositories/task_repository.dart';

sealed class TaskActionState {
  const TaskActionState();
}

final class TaskActionIdle extends TaskActionState {
  const TaskActionIdle();
}

final class TaskActionInProgress extends TaskActionState {
  const TaskActionInProgress();
}

/// The task changed on the server and must be loaded again.
final class TaskActionDone extends TaskActionState {
  final String message;

  const TaskActionDone(this.message);
}

final class TaskContractFound extends TaskActionState {
  final String contractId;

  const TaskContractFound(this.contractId);
}

final class TaskActionFailure extends TaskActionState {
  final Failure failure;

  const TaskActionFailure(this.failure);
}

/// One-off actions on the task detail page.
final class TaskActionsCubit extends Cubit<TaskActionState> {
  final TaskRepository taskRepository;
  final BidRepository bidRepository;

  TaskActionsCubit({
    required this.taskRepository,
    required this.bidRepository,
  }) : super(const TaskActionIdle());

  Future<void> selectBid({required String taskId, required String bidId}) {
    return _run(
      () => taskRepository.selectBid(taskId: taskId, bidId: bidId),
      (_) => const TaskActionDone('Bid selected'),
    );
  }

  Future<void> cancelTask(String taskId) {
    return _run(
      () => taskRepository.cancelTask(taskId),
      (_) => const TaskActionDone('Task cancelled'),
    );
  }

  Future<void> updateBid(String bidId, SubmitBidParams params) {
    return _run(
      () => bidRepository.updateBid(bidId, params),
      (_) => const TaskActionDone('Bid updated'),
    );
  }

  Future<void> findContract(String taskId) {
    return _run(
      () => taskRepository.getContractId(taskId),
      TaskContractFound.new,
    );
  }

  Future<void> _run<T>(
    Future<Either<Failure, T>> Function() action,
    TaskActionState Function(T value) onSuccess,
  ) async {
    if (state is TaskActionInProgress) {
      return;
    }
    emit(const TaskActionInProgress());
    final result = await action();
    if (!isClosed) {
      emit(result.fold(TaskActionFailure.new, onSuccess));
    }
  }
}
