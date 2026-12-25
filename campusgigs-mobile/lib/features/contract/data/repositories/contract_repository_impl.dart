import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';
import '../datasources/contract_local_datasource.dart';
import '../datasources/contract_remote_datasource.dart';

final class ContractRepositoryImpl implements ContractRepository {
  final ContractRemoteDataSource remoteDataSource;
  final ContractLocalDataSource localDataSource;

  const ContractRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, ContractEntity>> getContract(String contractId) async {
    try {
      final remote = await remoteDataSource.getContract(contractId);
      await localDataSource.cacheContract(remote);
      return right(remote);
    } on DioException catch (error) {
      final cached = await localDataSource.getContract(contractId);
      if (cached != null) {
        return right(cached);
      }
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, ContractEntity>> markDelivered(
    String contractId, {
    String? notes,
    List<AttachmentUpload> files = const [],
  }) {
    return _mutate(
      () => remoteDataSource.markDelivered(
        contractId,
        notes: notes,
        files: files,
      ),
    );
  }

  @override
  Future<Either<Failure, ContractEntity>> acceptDelivery(String contractId) {
    return _mutate(() => remoteDataSource.acceptDelivery(contractId));
  }

  @override
  Future<Either<Failure, ContractEntity>> requestRevision(
    String contractId,
    String reason,
  ) {
    return _mutate(
      () => remoteDataSource.requestRevision(contractId, reason),
    );
  }

  @override
  Future<Either<Failure, ContractEntity>> acceptMilestone({
    required String contractId,
    required String milestoneId,
  }) {
    return _mutate(
      () => remoteDataSource.acceptMilestone(
        contractId: contractId,
        milestoneId: milestoneId,
      ),
    );
  }

  @override
  Future<Either<Failure, ContractEntity>> deliverMilestone({
    required String contractId,
    required String milestoneId,
    required String notes,
    required String attachmentUrl,
  }) {
    return _mutate(
      () => remoteDataSource.deliverMilestone(
        contractId: contractId,
        milestoneId: milestoneId,
        notes: notes,
        attachmentUrl: attachmentUrl,
      ),
    );
  }

  Future<Either<Failure, ContractEntity>> _mutate(
    Future<dynamic> Function() request,
  ) async {
    try {
      final contract = await request();
      await localDataSource.cacheContract(contract);
      return right(contract);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    final message = error.message ?? 'Contract request failed';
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
