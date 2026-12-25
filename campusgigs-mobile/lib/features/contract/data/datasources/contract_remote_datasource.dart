import 'package:dio/dio.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/contract_model.dart';

abstract interface class ContractRemoteDataSource {
  Future<ContractModel> getContract(String contractId);
  Future<List<ContractModel>> getMyContracts();
  Future<ContractModel> markDelivered(
    String contractId, {
    String? notes,
    List<AttachmentUpload> files,
  });
  Future<ContractModel> acceptDelivery(String contractId);
  Future<ContractModel> requestRevision(String contractId, String reason);
  Future<ContractModel> acceptMilestone({
    required String contractId,
    required String milestoneId,
  });
}

final class ContractRemoteDataSourceImpl implements ContractRemoteDataSource {
  final DioClient dioClient;

  const ContractRemoteDataSourceImpl(this.dioClient);

  @override
  Future<ContractModel> getContract(String contractId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId',
    );
    return ContractModel.fromJson(_payload(response.data));
  }

  @override
  Future<ContractModel> markDelivered(
    String contractId, {
    String? notes,
    List<AttachmentUpload> files = const [],
  }) async {
    final formData = FormData.fromMap({
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (files.isNotEmpty)
        'files': [
          for (final file in files)
            await MultipartFile.fromFile(file.path, filename: file.fileName),
        ],
    });
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId/deliver',
      data: formData,
      options: Options(contentType: Headers.multipartFormDataContentType),
    );
    return ContractModel.fromJson(_payload(response.data));
  }

  @override
  Future<ContractModel> acceptDelivery(String contractId) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId/accept',
    );
    return ContractModel.fromJson(_payload(response.data));
  }

  @override
  Future<ContractModel> requestRevision(
    String contractId,
    String reason,
  ) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId/revision',
      data: {'reason': reason},
    );
    return ContractModel.fromJson(_payload(response.data));
  }

  @override
  Future<ContractModel> acceptMilestone({
    required String contractId,
    required String milestoneId,
  }) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId/milestones/$milestoneId/accept',
    );
    return ContractModel.fromJson(_payload(response.data));
  }

  @override
  Future<List<ContractModel>> getMyContracts() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.me}/contracts',
    );
    return (response.data!['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(ContractModel.fromJson)
        .toList(growable: false);
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
