import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_context.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';
import '../datasources/dispute_remote_datasource.dart';

final class DisputeRepositoryImpl implements DisputeRepository {
  final DisputeRemoteDataSource remoteDataSource;

  const DisputeRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, DisputeEntity>> getDispute(String disputeId) {
    return _request(() => remoteDataSource.getDispute(disputeId));
  }

  @override
  Future<Either<Failure, DisputeEntity>> raiseDispute(
    RaiseDisputeParams params,
  ) {
    return _request(() => remoteDataSource.raiseDispute(params));
  }

  @override
  Future<Either<Failure, DisputeEntity>> submitEvidence(
    SubmitEvidenceParams params,
  ) {
    return _request(() => remoteDataSource.submitEvidence(params));
  }

  @override
  Future<Either<Failure, DisputeEntity>> withdrawDispute(String disputeId) {
    return _request(() => remoteDataSource.withdrawDispute(disputeId));
  }

  @override
  Future<Either<Failure, DisputeEntity>> assign(String disputeId) {
    return _request(() => remoteDataSource.assign(disputeId));
  }

  @override
  Future<Either<Failure, DisputeEntity>> openEvidenceWindow(String disputeId) {
    return _request(() => remoteDataSource.openEvidenceWindow(disputeId));
  }

  @override
  Future<Either<Failure, DisputeEntity>> deliberate(String disputeId) {
    return _request(() => remoteDataSource.deliberate(disputeId));
  }

  @override
  Future<Either<Failure, DisputeEntity>> resolve(ResolveDisputeParams params) {
    return _request(() => remoteDataSource.resolve(params));
  }

  Future<Either<Failure, DisputeEntity>> _request(
    Future<DisputeEntity> Function() request,
  ) async {
    try {
      return right(await request());
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'DISPUTE_REQUEST_FAILED'));
    }
  }

  @override
  Future<Either<Failure, DisputeEntity>> getDisputeForContract(
    String contractId,
  ) async {
    try {
      final disputes =
          await remoteDataSource.getDisputesForContract(contractId);
      return disputes.isEmpty
          ? left(const NotFoundFailure('No dispute found for this contract'))
          : right(disputes.first);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<DisputeContext> getContext(DisputeEntity dispute) async {
    final contract = await _optional(
      () => remoteDataSource.getContract(dispute.contractId),
    );
    final task = contract == null
        ? null
        : await _optional(() => remoteDataSource.getTask(contract.taskId));
    final userIds = <String>{
      dispute.raisedByUserId,
      if (contract != null) ...[contract.clientId, contract.freelancerId],
    }..removeWhere((id) => id.isEmpty || id == systemAdminUuid);
    final users = await Future.wait(
      userIds.map((id) => _optional(() => remoteDataSource.getUser(id))),
    );
    return DisputeContext(
      contract: contract,
      task: task,
      usersById: {for (final user in users.nonNulls) user.id: user},
    );
  }

  Future<T?> _optional<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException {
      return null;
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    final message = error.message ?? 'Dispute request failed';
    final statusCode = error.response?.statusCode;
    if (statusCode == null) {
      return NetworkFailure(message);
    }
    return switch (statusCode) {
      400 || 422 => ValidationFailure(message, const {}),
      401 || 403 => UnauthorizedFailure(message),
      404 => NotFoundFailure(message),
      >= 500 => ServerFailure(message, 'SERVER_ERROR'),
      _ => NetworkFailure(message),
    };
  }
}
