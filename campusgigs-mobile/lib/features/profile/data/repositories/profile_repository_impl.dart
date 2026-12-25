import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/profile_entity.dart';
import '../../domain/entities/report_entity.dart';
import '../../domain/entities/review_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;

  const ProfileRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, DashboardEntity>> getDashboard(
    String currentUserId,
  ) async {
    try {
      final profileFuture = remoteDataSource.getProfile(currentUserId);
      final walletFuture = remoteDataSource.getMyWallet();
      final tasksFuture = remoteDataSource.getMyTasks();
      final contractsFuture = remoteDataSource.getMyContracts();
      // Reports the first error and keeps the others from going unhandled.
      await Future.wait<Object>(
        [profileFuture, walletFuture, tasksFuture, contractsFuture],
      );

      return right(
        DashboardEntity(
          profile: await profileFuture,
          wallet: await walletFuture,
          postedTasks: await tasksFuture,
          activeContracts: await contractsFuture,
        ),
      );
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'PROFILE_DASHBOARD_FAILED'));
    }
  }

  @override
  Future<Either<Failure, ProfileEntity>> getProfile(String userId) async {
    try {
      final profile = await remoteDataSource.getProfile(userId);
      final reviews = await remoteDataSource.getReviews(userId);
      return right(profile.withReviews(reviews));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'PROFILE_LOAD_FAILED'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateProfile(
    UpdateProfileParams params,
  ) async {
    try {
      await remoteDataSource.updateProfile(params);
      return right(unit);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, ReviewEntity>> submitReview(
    SubmitReviewParams params,
  ) async {
    try {
      return right(await remoteDataSource.submitReview(params));
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'REVIEW_SUBMIT_FAILED'));
    }
  }

  @override
  Future<Either<Failure, ReportEntity>> submitReport(
    String reportedUserId,
    String category,
    String? description,
  ) async {
    try {
      return right(
        await remoteDataSource.submitReport(
          reportedUserId,
          category,
          description,
        ),
      );
    } on DioException catch (error) {
      return left(_failureFrom(error));
    } on Object catch (error) {
      return left(ServerFailure(error.toString(), 'REPORT_SUBMIT_FAILED'));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    final message = error.message ?? 'Profile request failed';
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
