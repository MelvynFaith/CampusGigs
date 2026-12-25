import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/admin_items.dart';
import '../entities/admin_section.dart';

typedef AdminPage = ({List<Object> items, bool isLast});

abstract interface class AdminRepository {
  Future<Either<Failure, AdminOverview>> getOverview();

  /// One page of a section. The item type depends on [section].
  Future<Either<Failure, AdminPage>> getSection(
    AdminSection section, {
    required int page,
    String search = '',
    String? filter,
  });

  Future<Either<Failure, Unit>> deactivateUser(String userId);

  Future<Either<Failure, Unit>> removeTask(String taskId);

  Future<Either<Failure, Unit>> refundContract(String contractId);

  Future<Either<Failure, Unit>> resolveReport(
    String reportId, {
    required String status,
    required String adminNote,
  });
}
