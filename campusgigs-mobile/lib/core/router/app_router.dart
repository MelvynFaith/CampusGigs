import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/contract/presentation/pages/active_contract_page.dart';
import '../../features/contract/presentation/pages/my_gigs_page.dart';
import '../../features/dispute/presentation/pages/admin_dispute_page.dart';
import '../../features/dispute/presentation/pages/dispute_page.dart';
import '../../features/notification/presentation/pages/notification_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/pages/splash_page.dart';
import '../../features/profile/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/task/presentation/pages/my_tasks_page.dart';
import '../../features/task/presentation/pages/post_task_page.dart';
import '../../features/task/presentation/pages/task_detail_page.dart';
import '../../features/task/presentation/pages/task_feed_page.dart';
import '../constants/route_constants.dart';

abstract interface class AuthBloc {
  bool get isAuthenticated;
  bool get isAdmin;
  Stream<Object?> get stream;
}

abstract final class AppRouter {
  static GoRouter create(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: RouteConstants.splash,
      refreshListenable: _GoRouterRefreshStream(authBloc.stream),
      redirect: (context, state) {
        final location = state.uri.path;
        // Splash + onboarding manage their own navigation; the login/register
        // pages are the auth gateway.
        final isPreAuthRoute = location == RouteConstants.splash ||
            location == RouteConstants.onboarding;
        final isAuthGateway = location == RouteConstants.login ||
            location == RouteConstants.register;
        final isPublicRoute = isPreAuthRoute || isAuthGateway;

        if (!authBloc.isAuthenticated && !isPublicRoute) {
          return RouteConstants.login;
        }

        // Signed-in users skip the auth gateway (but splash/onboarding are free
        // to route themselves).
        if (authBloc.isAuthenticated && isAuthGateway) {
          return RouteConstants.dashboard;
        }

        final isAdminDisputeRoute = location == '/disputes/admin' ||
            _matches(RouteConstants.adminDispute, location);
        if (isAdminDisputeRoute && !authBloc.isAdmin) {
          return RouteConstants.dashboard;
        }

        return null;
      },
      routes: [
        _route(
          path: RouteConstants.splash,
          child: const SplashPage(),
        ),
        _route(
          path: RouteConstants.onboarding,
          child: const OnboardingPage(),
        ),
        _route(
          path: RouteConstants.login,
          child: const LoginPage(),
        ),
        _route(
          path: RouteConstants.register,
          child: const RegisterPage(),
        ),
        _route(
          path: RouteConstants.tasks,
          child: const TaskFeedPage(),
        ),
        _route(
          path: RouteConstants.myTasks,
          child: const MyTasksPage(),
        ),
        _route(
          path: RouteConstants.myGigs,
          child: const MyGigsPage(),
        ),
        _route(
          path: RouteConstants.postTask,
          child: const PostTaskPage(),
        ),
        GoRoute(
          path: RouteConstants.taskDetail,
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: TaskDetailPage(taskId: state.pathParameters['id'] ?? ''),
          ),
        ),
        GoRoute(
          path: RouteConstants.contract,
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: ActiveContractPage(
              contractId: state.pathParameters['id'] ?? '',
            ),
          ),
        ),
        GoRoute(
          path: RouteConstants.chat,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final args = extra is Map ? extra : const {};
            return _transitionPage(
              state: state,
              child: ChatPage(
                contractId: state.pathParameters['id'] ?? '',
                taskId: (args['taskId'] ?? '').toString(),
                title: (args['title'] ?? 'Messages').toString(),
              ),
            );
          },
        ),
        GoRoute(
          path: '/disputes/admin',
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: const _AdminPanelPlaceholderPage(),
          ),
        ),
        GoRoute(
          path: RouteConstants.dispute,
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: DisputePage(disputeId: state.pathParameters['id'] ?? ''),
          ),
        ),
        GoRoute(
          path: RouteConstants.adminDispute,
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: AdminDisputePage(
              disputeId: state.pathParameters['id'] ?? '',
            ),
          ),
        ),
        _route(
          path: RouteConstants.dashboard,
          child: const DashboardPage(),
        ),
        _route(
          path: RouteConstants.notifications,
          child: const NotificationPage(),
        ),
        GoRoute(
          path: RouteConstants.profile,
          pageBuilder: (context, state) => _transitionPage(
            state: state,
            child: ProfilePage(userId: state.pathParameters['id'] ?? ''),
          ),
        ),
      ],
    );
  }

  static GoRoute _route({
    required String path,
    required Widget child,
  }) {
    return GoRoute(
      path: path,
      pageBuilder: (context, state) => _transitionPage(
        state: state,
        child: child,
      ),
    );
  }

  static CustomTransitionPage<void> _transitionPage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: child,
        );
      },
    );
  }

  static bool _matches(String pattern, String location) {
    final patternParts = pattern.split('/');
    final locationParts = location.split('/');
    if (patternParts.length != locationParts.length) {
      return false;
    }

    for (var index = 0; index < patternParts.length; index++) {
      final patternPart = patternParts[index];
      final locationPart = locationParts[index];
      if (patternPart.startsWith(':')) {
        continue;
      }
      if (patternPart != locationPart) {
        return false;
      }
    }

    return true;
  }
}

final class _AdminPanelPlaceholderPage extends StatelessWidget {
  const _AdminPanelPlaceholderPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        leading: IconButton(
          onPressed: () => context.go(RouteConstants.dashboard),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Open a dispute to review it in the admin workflow.'),
        ),
      ),
    );
  }
}

final class _GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<Object?> _subscription;

  _GoRouterRefreshStream(Stream<Object?> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
