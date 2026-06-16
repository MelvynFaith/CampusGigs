import '../../domain/entities/chat_attachment_entity.dart';

final class ChatAttachmentModel extends ChatAttachmentEntity {
  const ChatAttachmentModel({
    required super.id,
    required super.fileName,
    required super.contentType,
    required super.fileSize,
    required super.downloadUrl,
  });

  factory ChatAttachmentModel.fromJson(Map<String, dynamic> json) {
    return ChatAttachmentModel(
      id: (json['id'] ?? '').toString(),
      fileName: (json['fileName'] ?? 'attachment').toString(),
      contentType:
          (json['contentType'] ?? 'application/octet-stream').toString(),
      fileSize: _intFrom(json['fileSize']),
      downloadUrl: (json['downloadUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'contentType': contentType,
      'fileSize': fileSize,
      'downloadUrl': downloadUrl,
    };
  }

  static int _intFrom(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
