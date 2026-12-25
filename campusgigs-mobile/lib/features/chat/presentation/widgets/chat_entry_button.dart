import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../application/usecases/get_chat_unread_count_usecase.dart';
import '../../application/usecases/mark_chat_read_usecase.dart';

/// Button shown on the contract page that opens the chat thread and surfaces an
/// unread-message badge.
final class ChatEntryButton extends StatefulWidget {
  final String contractId;
  final String taskId;
  final String title;

  const ChatEntryButton({
    required this.contractId,
    required this.taskId,
    required this.title,
    super.key,
  });

  @override
  State<ChatEntryButton> createState() => _ChatEntryButtonState();
}

class _ChatEntryButtonState extends State<ChatEntryButton> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    final result =
        await GetIt.I<GetChatUnreadCountUseCase>()(widget.contractId);
    result.fold(
      (_) {},
      (count) {
        if (mounted) {
          setState(() => _unread = count);
        }
      },
    );
  }

  Future<void> _openChat() async {
    await context.push(
      '/contracts/${widget.contractId}/chat',
      extra: {'taskId': widget.taskId, 'title': widget.title},
    );
    // Explicitly mark the thread read on the way back (awaited) so the badge
    // can't flicker back from a stale unread-count race, then resync.
    await GetIt.I<MarkChatReadUseCase>()(widget.contractId);
    if (mounted) {
      setState(() => _unread = 0);
      unawaited(_refreshUnread());
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _unread > 0
        ? Badge.count(count: _unread, child: const Icon(Icons.chat_bubble_outline))
        : const Icon(Icons.chat_bubble_outline);
    return OutlinedButton.icon(
      onPressed: _openChat,
      icon: icon,
      label: const Text('Messages'),
    );
  }
}
