import 'package:equatable/equatable.dart';

class EvidenceAttachmentEntity extends Equatable {
  final String id;
  final String fileName;
  final String contentType;
  final int fileSize;

  /// Server-relative path under `/api/v1/disputes/...`.
  final String downloadUrl;

  const EvidenceAttachmentEntity({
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
