import 'package:equatable/equatable.dart';

class ChatAttachmentEntity extends Equatable {
  final String id;
  final String fileName;
  final String contentType;
  final int fileSize;

  /// Server-relative path, e.g. `/api/v1/contracts/{id}/messages/{id}/...`.
  final String downloadUrl;

  const ChatAttachmentEntity({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.fileSize,
    required this.downloadUrl,
  });

  bool get isImage => contentType.startsWith('image/');

  @override
  List<Object?> get props => [id, fileName, contentType, fileSize, downloadUrl];
}
