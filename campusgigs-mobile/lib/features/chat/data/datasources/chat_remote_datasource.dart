import 'package:dio/dio.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/chat_message_model.dart';

abstract interface class ChatRemoteDataSource {
  Future<List<ChatMessageModel>> getMessages(
    String contractId, {
    DateTime? before,
    int? size,
  });

  Future<ChatMessageModel> sendMessage(
    String contractId, {
    String? body,
    List<AttachmentUpload> files,
  });

  Future<void> markRead(String contractId);

  Future<int> unreadCount(String contractId);
}

final class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final DioClient dioClient;

  const ChatRemoteDataSourceImpl(this.dioClient);

  String _base(String contractId) =>
      '${ApiConstants.contracts}/$contractId/messages';

  @override
  Future<List<ChatMessageModel>> getMessages(
    String contractId, {
    DateTime? before,
    int? size,
  }) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      _base(contractId),
      queryParameters: {
        if (before != null) 'before': before.toUtc().toIso8601String(),
        if (size != null) 'size': size,
      },
    );
    final data = response.data?['data'];
    if (data is! List) {
      return const [];
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(ChatMessageModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ChatMessageModel> sendMessage(
    String contractId, {
    String? body,
    List<AttachmentUpload> files = const [],
  }) async {
    final formData = FormData.fromMap({
      if (body != null && body.isNotEmpty) 'body': body,
      if (files.isNotEmpty)
        'files': [
          for (final file in files)
            await MultipartFile.fromFile(file.path, filename: file.fileName),
        ],
    });

    final response = await dioClient.post<Map<String, dynamic>>(
      _base(contractId),
      data: formData,
      options: Options(contentType: Headers.multipartFormDataContentType),
    );
    return ChatMessageModel.fromJson(_payload(response.data));
  }

  @override
  Future<void> markRead(String contractId) async {
    await dioClient.put<Map<String, dynamic>>('${_base(contractId)}/read');
  }

  @override
  Future<int> unreadCount(String contractId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${_base(contractId)}/unread-count',
    );
    final data = _payload(response.data);
    final count = data['unreadCount'];
    if (count is num) {
      return count.toInt();
    }
    return int.tryParse(count?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
