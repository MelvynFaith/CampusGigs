import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/chat_message_model.dart';

abstract interface class ChatLocalDataSource {
  Future<List<ChatMessageModel>> getMessages(String contractId);
  Future<void> cacheMessages(String contractId, List<ChatMessageModel> messages);
}

final class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>(AppConstants.chatBox);

  @override
  Future<List<ChatMessageModel>> getMessages(String contractId) async {
    final box = await _box();
    final raw = box.get('chat_$contractId');
    if (raw is! List) {
      return const [];
    }
    return raw
        .whereType<Map>()
        .map((item) => ChatMessageModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  Future<void> cacheMessages(
    String contractId,
    List<ChatMessageModel> messages,
  ) async {
    final box = await _box();
    await box.put(
      'chat_$contractId',
      messages.map((message) => message.toJson()).toList(),
    );
  }
}
