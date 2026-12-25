import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/session_tokens.dart';
import '../../../core/theme/app_colors.dart';

/// Renders a server-stored attachment by its relative [downloadUrl]: images
/// inline, other files as a tappable tile that downloads and opens the
/// document. Reads the bearer token itself so callers don't have to plumb it.
/// Shared by chat messages and dispute evidence.
final class RemoteAttachmentView extends StatefulWidget {
  final String downloadUrl;
  final String fileName;
  final String contentType;
  final int fileSize;

  /// When true the tile is tinted for a coloured (e.g. own-message) bubble.
  final bool highlight;

  const RemoteAttachmentView({
    required this.downloadUrl,
    required this.fileName,
    required this.contentType,
    required this.fileSize,
    this.highlight = false,
    super.key,
  });

  @override
  State<RemoteAttachmentView> createState() => _RemoteAttachmentViewState();
}

class _RemoteAttachmentViewState extends State<RemoteAttachmentView> {
  String? _token;
  bool _downloading = false;

  bool get _isImage => widget.contentType.startsWith('image/');
  String get _url => '$baseUrl${widget.downloadUrl}';
  Map<String, String> get _headers => {
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    final token = await GetIt.I<FlutterSecureStorage>()
        .read(key: SessionTokens.accessTokenKey);
    if (mounted) {
      setState(() => _token = token);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_token == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 6),
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return _isImage ? _imagePreview() : _fileTile(context);
  }

  Widget _imagePreview() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200, maxWidth: 240),
          child: Image.network(
            _url,
            headers: _headers,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) {
                return child;
              }
              return const SizedBox(
                height: 120,
                width: 160,
                child: Center(child: CircularProgressIndicator()),
              );
            },
            errorBuilder: (context, error, stackTrace) => const SizedBox(
              height: 120,
              width: 160,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fileTile(BuildContext context) {
    final onSurface = widget.highlight ? Colors.white : AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        onTap: _downloading ? null : () => _openFile(context),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (widget.highlight ? Colors.white : AppColors.primary)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _downloading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: onSurface,
                      ),
                    )
                  : Icon(Icons.insert_drive_file_outlined, color: onSurface),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _readableSize(widget.fileSize),
                      style: TextStyle(
                        color: onSurface.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFile(BuildContext context) async {
    setState(() => _downloading = true);
    try {
      final response = await GetIt.I<DioClient>().get<List<int>>(
        _url,
        options: Options(responseType: ResponseType.bytes),
      );
      final dir = await getTemporaryDirectory();
      // The name comes from another user: never let it point elsewhere.
      final name = widget.fileName.split(RegExp(r'[/\\]')).last;
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(response.data ?? const []);
      await OpenFilex.open(file.path);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open attachment')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  String _readableSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
