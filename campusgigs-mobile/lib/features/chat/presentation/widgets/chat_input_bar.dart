import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/theme/app_colors.dart';

final class ChatInputBar extends StatefulWidget {
  final bool isSending;
  final void Function(String? body, List<AttachmentUpload> files) onSend;

  const ChatInputBar({
    required this.isSending,
    required this.onSend,
    super.key,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  final List<AttachmentUpload> _files = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) {
      return;
    }
    setState(() {
      for (final file in result.files) {
        final path = file.path;
        if (path != null) {
          _files.add(AttachmentUpload(path: path, fileName: file.name));
        }
      }
    });
  }

  void _removeFile(int index) {
    setState(() => _files.removeAt(index));
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty && _files.isEmpty) {
      return;
    }
    widget.onSend(text.isEmpty ? null : text, List.unmodifiable(_files));
    _controller.clear();
    setState(_files.clear);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.cardBackground)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_files.isNotEmpty) _selectedFiles(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: widget.isSending ? null : _pickFiles,
                  icon: const Icon(Icons.attach_file),
                  color: AppColors.primary,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'Type a message…',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _sendButton(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectedFiles() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (var index = 0; index < _files.length; index++)
            Chip(
              label: Text(
                _files[index].fileName,
                overflow: TextOverflow.ellipsis,
              ),
              onDeleted: widget.isSending ? null : () => _removeFile(index),
            ),
        ],
      ),
    );
  }

  Widget _sendButton() {
    if (widget.isSending) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton.filled(
      onPressed: _submit,
      icon: const Icon(Icons.send),
      style: IconButton.styleFrom(backgroundColor: AppColors.primary),
    );
  }
}
