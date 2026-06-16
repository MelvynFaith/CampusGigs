import 'package:equatable/equatable.dart';

/// A local file the user picked to upload (chat message or dispute evidence).
class AttachmentUpload extends Equatable {
  final String path;
  final String fileName;

  const AttachmentUpload({
    required this.path,
    required this.fileName,
  });

  @override
  List<Object?> get props => [path, fileName];
}
