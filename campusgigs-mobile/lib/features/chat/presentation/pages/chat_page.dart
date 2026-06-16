import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/chat_message_bubble.dart';

final class ChatPage extends StatelessWidget {
  final String contractId;
  final String taskId;
  final String title;

  const ChatPage({
    required this.contractId,
    required this.taskId,
    this.title = 'Messages',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: GetIt.I<FlutterSecureStorage>()
          .read(key: AuthInterceptor.accessTokenKey),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final token = snapshot.data ?? '';
        return BlocProvider<ChatBloc>(
          create: (_) => GetIt.I<ChatBloc>()
            ..add(ChatStarted(
              contractId: contractId,
              taskId: taskId,
              jwt: token,
            )),
          child: _ChatView(title: title),
        );
      },
    );
  }
}

final class _ChatView extends StatefulWidget {
  final String title;

  const _ChatView({required this.title});

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final ScrollController _scrollController = ScrollController();
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels <=
        _scrollController.position.minScrollExtent + 40) {
      context.read<ChatBloc>().add(const ChatLoadMoreRequested());
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  String _currentUserId(BuildContext context) {
    final state = context.read<AuthBloc>().state;
    return state is AuthAuthenticated ? state.user.id : '';
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _currentUserId(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: BlocConsumer<ChatBloc, ChatState>(
        listenWhen: (previous, current) => current is ChatLoaded,
        listener: (context, state) {
          if (state is ChatLoaded) {
            if (state.actionError != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.actionError!.message)),
              );
            }
            // New message appended at the bottom -> follow it.
            if (state.messages.length > _lastCount && !state.isLoadingMore) {
              _jumpToBottom();
            }
            _lastCount = state.messages.length;
          }
        },
        builder: (context, state) {
          return switch (state) {
            ChatError() => Padding(
                padding: const EdgeInsets.all(16),
                child: ApiErrorWidget(
                  failure: state.failure,
                  onRetry: () => context.read<ChatBloc>().add(
                        const ChatLoadMoreRequested(),
                      ),
                ),
              ),
            ChatLoaded() => _loaded(context, state, currentUserId),
            _ => const Center(child: CircularProgressIndicator()),
          };
        },
      ),
    );
  }

  Widget _loaded(
    BuildContext context,
    ChatLoaded state,
    String currentUserId,
  ) {
    return Column(
      children: [
        if (state.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        Expanded(
          child: state.messages.isEmpty
              ? const Center(
                  child: Text(
                    'No messages yet. Say hello!',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: state.messages.length,
                  itemBuilder: (context, index) {
                    final ChatMessageEntity message = state.messages[index];
                    return ChatMessageBubble(
                      message: message,
                      mine: message.isMine(currentUserId),
                    );
                  },
                ),
        ),
        ChatInputBar(
          isSending: state.isSending,
          onSend: (body, files) => context.read<ChatBloc>().add(
                ChatMessageSubmitted(body: body, files: files),
              ),
        ),
      ],
    );
  }
}
