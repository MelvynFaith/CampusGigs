import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_local_datasource.dart';
import '../datasources/chat_remote_datasource.dart';

final class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remoteDataSource;
  final ChatLocalDataSource localDataSource;

  const ChatRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
    String contractId, {
    DateTime? before,
    int? size,
  }) async {
    try {
      final messages = await remoteDataSource.getMessages(
        contractId,
        before: before,
        size: size,
      );
      // Only the first (newest) page is cached for offline display.
      if (before == null) {
        await localDataSource.cacheMessages(contractId, messages);
      }
      return right(messages);
    } on DioException catch (error) {
      if (before == null) {
        final cached = await localDataSource.getMessages(contractId);
        if (cached.isNotEmpty) {
          return right(cached);
        }
      }
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, ChatMessageEntity>> sendMessage(
    String contractId, {
    String? body,
    List<AttachmentUpload> files = const [],
  }) async {
    try {
      final message = await remoteDataSource.sendMessage(
        contractId,
        body: body,
        files: files,
      );
      return right(message);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> markRead(String contractId) async {
    try {
      await remoteDataSource.markRead(contractId);
      return right(unit);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  @override
  Future<Either<Failure, int>> unreadCount(String contractId) async {
    try {
      final count = await remoteDataSource.unreadCount(contractId);
      return right(count);
    } on DioException catch (error) {
      return left(_failureFrom(error));
    }
  }

  Failure _failureFrom(DioException error) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    final message = error.message ?? 'Chat request failed';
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
