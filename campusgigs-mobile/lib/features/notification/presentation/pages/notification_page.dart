import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../domain/entities/notification_entity.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';
import '../widgets/notification_tile.dart';

final class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = GetIt.I<NotificationBloc>()
      ..add(const NotificationRefreshRequested());
    return BlocProvider<NotificationBloc>.value(
      value: bloc,
      child: const _NotificationView(),
    );
  }
}

final class _NotificationView extends StatefulWidget {
  const _NotificationView();

  @override
  State<_NotificationView> createState() => _NotificationViewState();
}

class _NotificationViewState extends State<_NotificationView> {
  final ScrollController _scrollController = ScrollController();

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
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      context.read<NotificationBloc>().add(
            const NotificationLoadMoreRequested(),
          );
    }
  }

  void _open(BuildContext context, NotificationEntity notification) {
    context
        .read<NotificationBloc>()
        .add(NotificationMarkReadRequested(notification.id));
    final referenceId = notification.referenceId;
    if (referenceId == null || referenceId.isEmpty) {
      return;
    }
    switch (notification.referenceType) {
      case 'TASK':
        context.push(RouteConstants.taskDetail.replaceFirst(':id', referenceId));
      case 'CONTRACT':
        context.push(RouteConstants.contract.replaceFirst(':id', referenceId));
      case 'DISPUTE':
        context.push(RouteConstants.dispute.replaceFirst(':id', referenceId));
      case 'CHAT':
        context.push(
          RouteConstants.chat.replaceFirst(':id', referenceId),
          extra: {
            'taskId': notification.taskId ?? '',
            'title': 'Messages',
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(RouteConstants.dashboard),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          BlocBuilder<NotificationBloc, NotificationState>(
            buildWhen: (previous, current) =>
                previous.unreadCount != current.unreadCount,
            builder: (context, state) {
              if (state.unreadCount == 0) {
                return const SizedBox.shrink();
              }
              return TextButton(
                onPressed: () => context
                    .read<NotificationBloc>()
                    .add(const NotificationMarkAllReadRequested()),
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationBloc, NotificationState>(
        builder: (context, state) {
          if (state.status == NotificationStatus.loading &&
              state.notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == NotificationStatus.failure &&
              state.notifications.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: ApiErrorWidget(
                failure: state.failure!,
                onRetry: () => context
                    .read<NotificationBloc>()
                    .add(const NotificationRefreshRequested()),
              ),
            );
          }
          if (state.notifications.isEmpty) {
            return const _EmptyState();
          }
          return RefreshIndicator(
            onRefresh: () async => context
                .read<NotificationBloc>()
                .add(const NotificationRefreshRequested()),
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.notifications.length + (state.isLoadingMore ? 1 : 0),
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                if (index >= state.notifications.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final notification = state.notifications[index];
                return NotificationTile(
                  notification: notification,
                  onTap: () => _open(context, notification),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_none,
            size: 64,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            'No notifications yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'Bids, contract updates and disputes will show up here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
