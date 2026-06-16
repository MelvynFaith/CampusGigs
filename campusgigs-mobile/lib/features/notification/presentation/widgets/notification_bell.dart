import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';

/// App-bar bell that shows the live unread count and opens the notification
/// page. Backed by the shared singleton [NotificationBloc] so the page and the
/// badge stay in sync and the SSE stream survives navigation.
final class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: GetIt.I<FlutterSecureStorage>()
          .read(key: AuthInterceptor.accessTokenKey),
      builder: (context, snapshot) {
        final bloc = GetIt.I<NotificationBloc>();
        if (snapshot.connectionState == ConnectionState.done &&
            bloc.state.status == NotificationStatus.initial) {
          bloc.add(NotificationStarted(snapshot.data ?? ''));
        }
        return BlocProvider<NotificationBloc>.value(
          value: bloc,
          child: BlocBuilder<NotificationBloc, NotificationState>(
            buildWhen: (previous, current) =>
                previous.unreadCount != current.unreadCount,
            builder: (context, state) {
              return IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.push(RouteConstants.notifications),
                icon: Badge(
                  isLabelVisible: state.unreadCount > 0,
                  label: Text(
                    state.unreadCount > 99 ? '99+' : '${state.unreadCount}',
                  ),
                  child: const Icon(Icons.notifications_outlined),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
