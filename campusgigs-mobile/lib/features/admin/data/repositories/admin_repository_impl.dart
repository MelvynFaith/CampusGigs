import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../dispute/data/models/dispute_model.dart';
import '../../../task/data/models/task_model.dart';
import '../../domain/entities/admin_items.dart';
import '../../domain/entities/admin_section.dart';
import '../../domain/repositories/admin_repository.dart';

final class AdminRepositoryImpl implements AdminRepository {
  static const int _pageSize = 20;

  final DioClient dioClient;

  const AdminRepositoryImpl(this.dioClient);

  @override
  Future<Either<Failure, AdminOverview>> getOverview() {
    return _guard(() async {
      final response = await dioClient.get<Map<String, dynamic>>(
        '${ApiConstants.admin}/overview',
      );
      return AdminOverview.fromJson(_data(response));
    });
  }

  @override
  Future<Either<Failure, AdminPage>> getSection(
    AdminSection section, {
    required int page,
    String search = '',
    String? filter,
  }) {
    return _guard(() async {
      final response = await dioClient.get<Map<String, dynamic>>(
        '${ApiConstants.admin}/${_path(section)}',
        queryParameters: {
          'page': page,
          'size': _pageSize,
          if (search.isNotEmpty) 'search': search,
          if (filter != null) ..._filterQuery(section, filter),
        },
      );
      final data = _data(response);
      return (
        items: (data['content'] as List)
            .cast<Map<String, dynamic>>()
            .map((json) => _item(section, json))
            .toList(growable: false),
        isLast: data['last'] as bool,
      );
    });
  }

  @override
  Future<Either<Failure, Unit>> deactivateUser(String userId) {
    return _action(
      () => dioClient.put('${ApiConstants.admin}/users/$userId/deactivate'),
    );
  }

  @override
  Future<Either<Failure, Unit>> removeTask(String taskId) {
    return _action(
      () => dioClient.put('${ApiConstants.admin}/tasks/$taskId/remove'),
    );
  }

  @override
  Future<Either<Failure, Unit>> refundContract(String contractId) {
    return _action(
      () => dioClient.post(
        '${ApiConstants.admin}/contracts/$contractId/refund',
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> resolveReport(
    String reportId, {
    required String status,
    required String adminNote,
  }) {
    return _action(
      () => dioClient.patch(
        '${ApiConstants.admin}/reports/$reportId/resolve',
        data: {
          'status': status,
          if (adminNote.trim().isNotEmpty) 'adminNote': adminNote.trim(),
        },
      ),
    );
  }

  String _path(AdminSection section) {
    return switch (section) {
      AdminSection.auditLogs => 'audit-logs',
      _ => section.name,
    };
  }

  Map<String, Object> _filterQuery(AdminSection section, String filter) {
    return switch (section) {
      AdminSection.users => {'active': filter == 'ACTIVE'},
      AdminSection.contracts when filter == 'OVERDUE' => {'overdue': true},
      AdminSection.auditLogs => {'entityType': filter},
      _ => {'status': filter},
    };
  }

  Object _item(AdminSection section, Map<String, dynamic> json) {
    return switch (section) {
      AdminSection.users => AdminUserItem.fromJson(json),
      AdminSection.tasks => TaskModel.fromJson(json),
      AdminSection.contracts => AdminContractItem.fromJson(json),
      AdminSection.disputes => DisputeModel.fromJson(json),
      AdminSection.auditLogs => AdminAuditLogItem.fromJson(json),
      AdminSection.reports => AdminReportItem.fromJson(json),
      AdminSection.overview => throw ArgumentError('Overview has no items'),
    };
  }

  Map<String, dynamic> _data(Response<Map<String, dynamic>> response) {
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<Either<Failure, Unit>> _action(
    Future<Response<dynamic>> Function() request,
  ) {
    return _guard(() async {
      await request();
      return unit;
    });
  }

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() request) async {
    try {
      return right(await request());
    } on DioException catch (error) {
      final failure = error.error;
      return left(
        failure is Failure
            ? failure
            : NetworkFailure(error.message ?? 'Admin request failed'),
      );
    }
  }
}
