import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../task/data/models/task_model.dart';
import '../../domain/entities/dispute_context.dart';
import '../../domain/repositories/dispute_repository.dart';
import '../models/dispute_model.dart';

abstract interface class DisputeRemoteDataSource {
  Future<DisputeModel> getDispute(String disputeId);
  Future<List<DisputeModel>> getDisputesForContract(String contractId);
  Future<DisputeContract> getContract(String contractId);
  Future<TaskModel> getTask(String taskId);
  Future<DisputeParty> getUser(String userId);
  Future<DisputeModel> raiseDispute(RaiseDisputeParams params);
  Future<DisputeModel> submitEvidence(SubmitEvidenceParams params);
  Future<DisputeModel> withdrawDispute(String disputeId);
  Future<DisputeModel> assign(String disputeId);
  Future<DisputeModel> openEvidenceWindow(String disputeId);
  Future<DisputeModel> deliberate(String disputeId);
  Future<DisputeModel> resolve(ResolveDisputeParams params);
}

final class DisputeRemoteDataSourceImpl implements DisputeRemoteDataSource {
  final DioClient dioClient;

  const DisputeRemoteDataSourceImpl(this.dioClient);

  @override
  Future<DisputeModel> getDispute(String disputeId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.disputes}/$disputeId',
    );
    return DisputeModel.fromJson(_payload(response.data));
  }

  @override
  Future<DisputeModel> raiseDispute(RaiseDisputeParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      ApiConstants.disputes,
      data: params.toJson(),
    );
    return DisputeModel.fromJson(_payload(response.data));
  }

  @override
  Future<DisputeModel> submitEvidence(SubmitEvidenceParams params) async {
    final formData = FormData.fromMap({
      'description': params.description,
      if (params.files.isNotEmpty)
        'files': [
          for (final file in params.files)
            await MultipartFile.fromFile(file.path, filename: file.fileName),
        ],
    });
    await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.disputes}/${params.disputeId}/evidence',
      data: formData,
      options: Options(contentType: Headers.multipartFormDataContentType),
    );
    return getDispute(params.disputeId);
  }

  @override
  Future<DisputeModel> withdrawDispute(String disputeId) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.disputes}/$disputeId/withdraw',
    );
    return DisputeModel.fromJson(_payload(response.data));
  }

  @override
  Future<DisputeModel> assign(String disputeId) {
    return _adminAction(disputeId, 'assign');
  }

  @override
  Future<DisputeModel> openEvidenceWindow(String disputeId) {
    return _adminAction(disputeId, 'evidence-window');
  }

  @override
  Future<DisputeModel> deliberate(String disputeId) {
    return _adminAction(disputeId, 'deliberate');
  }

  @override
  Future<DisputeModel> resolve(ResolveDisputeParams params) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.disputes}/${params.disputeId}/resolve',
      data: params.toJson(),
    );
    return DisputeModel.fromJson(_payload(response.data));
  }

  Future<DisputeModel> _adminAction(String disputeId, String action) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.disputes}/$disputeId/$action',
    );
    return DisputeModel.fromJson(_payload(response.data));
  }

  @override
  Future<List<DisputeModel>> getDisputesForContract(String contractId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      ApiConstants.disputes,
      queryParameters: {'contractId': contractId},
    );
    return (response.data!['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(DisputeModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<DisputeContract> getContract(String contractId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId',
    );
    return DisputeContract.fromJson(_payload(response.data));
  }

  @override
  Future<TaskModel> getTask(String taskId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId',
    );
    return TaskModel.fromJson(
      _payload(response.data)['task'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DisputeParty> getUser(String userId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '$apiVersion/users/$userId',
    );
    return DisputeParty.fromJson(_payload(response.data));
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
