
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../admin/presentation/pages/admin_dashboard_page.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../contract/domain/entities/contract_entity.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/dashboard_panel.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/section_empty_state.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../task/domain/entities/task_entity.dart';
import '../../domain/entities/profile_entity.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';

final class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final userId = _currentUserId(authState);
    final roles = authState is AuthAuthenticated
        ? authState.user.roles
        : const <String>[];
    final isAdmin = roles.contains('ROLE_ADMIN');

    if (isAdmin) {
      return AdminDashboardPage(currentUserId: userId);
    }

    return BlocProvider<ProfileBloc>(
      create: (_) =>
          GetIt.I<ProfileBloc>()..add(DashboardLoadRequested(userId)),
      child: _DashboardView(currentUserId: userId),
    );
  }

  String _currentUserId(AuthState state) {
    return state is AuthAuthenticated ? state.user.id : '';
  }
}

final class _DashboardView extends StatelessWidget {
  final String currentUserId;

  const _DashboardView({required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ProfileFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure.message)),
          );
        }
      },
      buildWhen: (previous, current) => previous != current,
      builder: (context, state) {
        final authState = context.watch<AuthBloc>().state;
        final roles = authState is AuthAuthenticated
            ? authState.user.roles
            : const <String>[];
        final isClient = roles.contains('ROLE_CLIENT');
        final contentState = switch (state) {
          DashboardSuccess() => state,
          ProfileLoading() when state.previous is DashboardSuccess =>
            state.previous as DashboardSuccess,
          ProfileFailure() when state.previous is DashboardSuccess =>
            state.previous as DashboardSuccess,
          _ => null,
        };

        return LoadingOverlay(
          isLoading: state is ProfileLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Wallet'),
              actions: [
                const NotificationBell(),
                IconButton(
                  tooltip: 'Logout',
                  onPressed: () {
                    context.read<AuthBloc>().add(const AuthLogoutRequested());
                  },
                  icon: const Icon(Icons.logout_rounded),
                ),
                const SizedBox(width: 4),
              ],
            ),
            bottomNavigationBar: AppBottomNav(
              currentIndex: 2,
              fabIcon: isClient ? Icons.add_rounded : Icons.search_rounded,
              onFabTap: () => context.go(
                isClient ? RouteConstants.postTask : RouteConstants.tasks,
              ),
              onTap: (i) {
                switch (i) {
                  case 0:
                    context.go(RouteConstants.tasks);
                  case 1:
                    context.go(RouteConstants.myGigs);
                  case 2:
                    break;
                  case 3:
                    context.go(RouteConstants.profile
                        .replaceFirst(':id', currentUserId));
                }
              },
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final width = MediaQuery.sizeOf(context).width;
                final padding = width > 600 ? 24.0 : 16.0;

                if (state is ProfileFailure && contentState == null) {
                  return Padding(
                    padding: EdgeInsets.all(padding),
                    child: ApiErrorWidget(
                      failure: state.failure,
                      onRetry: () => context
                          .read<ProfileBloc>()
                          .add(DashboardLoadRequested(currentUserId)),
                    ),
                  );
                }

                if (contentState == null) {
                  return const SizedBox.shrink();
                }

                return _DashboardContent(
                  dashboard: contentState.dashboard,
                  width: width,
                  padding: padding,
                  failure: state is ProfileFailure ? state.failure : null,
                  onRetry: () => context
                      .read<ProfileBloc>()
                      .add(DashboardLoadRequested(currentUserId)),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

final class _DashboardContent extends StatelessWidget {
  final DashboardEntity dashboard;
  final double width;
  final double padding;
  final Failure? failure;
  final VoidCallback onRetry;

  const _DashboardContent({
    required this.dashboard,
    required this.width,
    required this.padding,
    required this.failure,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final roles = authState is AuthAuthenticated
        ? authState.user.roles
        : const <String>[];
    final isClient = roles.contains('ROLE_CLIENT');
    final isFreelancer = roles.contains('ROLE_FREELANCER');
    final isWide = width > 600;
    final sections = <Widget>[
      if (failure != null) ApiErrorWidget(failure: failure!, onRetry: onRetry),
      _ProfileHeader(dashboard: dashboard, roles: roles),
      _WalletCard(dashboard: dashboard, isFreelancer: isFreelancer),
      if (isWide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isClient)
              Expanded(child: _PostedTasksCard(tasks: dashboard.postedTasks)),
            if (isClient && isFreelancer) const SizedBox(width: 16),
            if (isFreelancer)
              Expanded(
                child: _ContractsCard(contracts: dashboard.activeContracts),
              ),
          ],
        )
      else ...[
        if (isClient) _PostedTasksCard(tasks: dashboard.postedTasks),
        if (isFreelancer) _ContractsCard(contracts: dashboard.activeContracts),
      ],
    ];

    return RefreshIndicator(
      onRefresh: () async => onRetry(),
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 16),
        itemCount: sections.length,
        itemBuilder: (context, index) {
          return Padding(
            padding:
                EdgeInsets.only(bottom: index == sections.length - 1 ? 0 : 16),
            child: sections[index],
          );
        },
      ),
    );
  }
}

final class _ProfileHeader extends StatelessWidget {
  final DashboardEntity dashboard;
  final List<String> roles;

  const _ProfileHeader({
    required this.dashboard,
    required this.roles,
  });

  @override
  Widget build(BuildContext context) {
    final profile = dashboard.profile;
    final displayName =
        profile.fullName.isEmpty ? profile.username : profile.fullName;

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CgAvatar(
                displayName,
                size: 52,
                ring: true,
                imageUrl: profile.profilePictureUrl,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text('@${profile.username}',
                        style: AppTextStyles.sub.copyWith(fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: profile.reputationScore.toStringAsFixed(1),
                  label: 'Reputation',
                  leadingStar: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  value: '${roles.length}',
                  label: roles.length == 1 ? 'Role' : 'Roles',
                ),
              ),
            ],
          ),
          if (roles.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final role in roles)
                  AppChip(role.replaceFirst('ROLE_', ''), tiny: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

final class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final bool leadingStar;

  const _StatTile({
    required this.value,
    required this.label,
    this.leadingStar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.screen,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (leadingStar) ...[
                const Icon(Icons.star_rounded, size: 16, color: AppColors.star),
                const SizedBox(width: 6),
              ],
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(label, style: AppTextStyles.sub.copyWith(fontSize: 11.5)),
        ],
      ),
    );
  }
}

final class _WalletCard extends StatefulWidget {
  final DashboardEntity dashboard;
  final bool isFreelancer;

  const _WalletCard({required this.dashboard, required this.isFreelancer});

  @override
  State<_WalletCard> createState() => _WalletCardState();
}

final class _WalletCardState extends State<_WalletCard> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = widget.dashboard.wallet;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroPanel(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available balance',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 6),
                MoneyText(wallet.availableBalance, size: 42, color: Colors.white),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _HeroStat(
                      label: 'In escrow',
                      value: wallet.lockedBalance,
                      valueColor: AppColors.lime,
                    ),
                    Container(
                      width: 1,
                      height: 34,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    _HeroStat(
                      label: widget.isFreelancer ? 'Pending' : 'Total',
                      value: widget.isFreelancer
                          ? wallet.pendingRelease
                          : wallet.balance,
                      valueColor: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: CgButton.lime(
                        label: 'Withdraw',
                        small: true,
                        onPressed: _submitWithdraw,
                      ),
                    ),
                    if (!widget.isFreelancer) ...[
                      const SizedBox(width: 10),
                      Expanded(child: _SoftButton(label: 'Top up', onTap: _submit)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DashboardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isFreelancer ? 'Withdraw amount' : 'Top up / withdraw',
                  style: AppTextStyles.eyebrow,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    prefixText: r'$ ',
                    hintText: '0.00',
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value ?? '');
                    if (amount == null || amount < 1) {
                      return 'Minimum amount is 1.00';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    context.read<ProfileBloc>().add(
          WalletTopUpRequested(
            TopUpWalletParams(
              amount: double.parse(_amountController.text),
            ),
          ),
        );
    _amountController.clear();
  }

  void _submitWithdraw() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
          WalletWithdrawRequested(
            TopUpWalletParams(amount: double.parse(_amountController.text)),
          ),
        );
    _amountController.clear();
  }
}

final class _HeroStat extends StatelessWidget {
  final String label;
  final num value;
  final Color valueColor;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 3),
        MoneyText(value, size: 16, color: valueColor),
      ],
    );
  }
}

final class _SoftButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SoftButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 42,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _PostedTasksCard extends StatelessWidget {
  final List<TaskEntity> tasks;

  const _PostedTasksCard({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final visibleTasks = tasks
        .where((task) => task.status != TaskStatus.completed)
        .toList(growable: false)
      ..sort(
        (a, b) => _lastStateUpdate(b).compareTo(_lastStateUpdate(a)),
      );
    final recentTasks = visibleTasks.take(5).toList(growable: false);

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Posted tasks', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (recentTasks.isEmpty)
            const SectionEmptyState(
              icon: Icons.add_task_outlined,
              title: 'No current gigs',
              message: 'Non-completed tasks you create will show up here.',
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentTasks.length,
              itemBuilder: (context, index) {
                final task = recentTasks[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == recentTasks.length - 1 ? 0 : 10,
                  ),
                  child: Material(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      title: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(task.category),
                      trailing: StatusBadge(status: _taskStatus(task.status)),
                      onTap: () => context.go(
                        RouteConstants.taskDetail.replaceFirst(':id', task.id),
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go(RouteConstants.myTasks),
              child: const Text('See all'),
            ),
          ),
        ],
      ),
    );
  }

  DateTime _lastStateUpdate(TaskEntity task) {
    return task.updatedAt ?? task.createdAt;
  }

  String _taskStatus(TaskStatus status) {
    return switch (status) {
      TaskStatus.open => 'OPEN',
      TaskStatus.inProgress => 'IN_PROGRESS',
      TaskStatus.pendingReview => 'PENDING_REVIEW',
      TaskStatus.completed => 'COMPLETED',
      TaskStatus.disputed => 'DISPUTED',
      TaskStatus.autoDisputed => 'AUTO_DISPUTED',
      TaskStatus.cancelled => 'CANCELLED',
      TaskStatus.refunded => 'REFUNDED',
      TaskStatus.partiallySettled => 'PARTIALLY_SETTLED',
    };
  }
}

final class _ContractsCard extends StatelessWidget {
  final List<ContractEntity> contracts;

  const _ContractsCard({required this.contracts});

  @override
  Widget build(BuildContext context) {
    final visibleContracts = contracts
        .where((contract) => contract.status != ContractStatus.completed)
        .toList(growable: false)
      ..sort(
        (a, b) => _createdAtOf(b).compareTo(_createdAtOf(a)),
      );
    final recentContracts = visibleContracts.take(5).toList(growable: false);

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Gigs',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (recentContracts.isEmpty)
            const SectionEmptyState(
              icon: Icons.assignment_outlined,
              title: 'No current gigs yet',
              message: 'Non-completed contracts will appear here.',
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentContracts.length,
              itemBuilder: (context, index) {
                final contract = recentContracts[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == recentContracts.length - 1 ? 0 : 10,
                  ),
                  child: Material(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      title: Text(
                        contract.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        NumberFormat.currency(symbol: r'$')
                            .format(contract.escrowTotal),
                      ),
                      trailing:
                          StatusBadge(status: _contractStatus(contract.status)),
                      onTap: () => context.push(
                        RouteConstants.taskDetail
                            .replaceFirst(':id', contract.taskId),
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go(RouteConstants.myGigs),
              child: const Text('See all'),
            ),
          ),
        ],
      ),
    );
  }

  DateTime _createdAtOf(ContractEntity contract) {
    return contract.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _contractStatus(ContractStatus status) {
    return switch (status) {
      ContractStatus.active => 'IN_PROGRESS',
      ContractStatus.delivered => 'PENDING_REVIEW',
      ContractStatus.pendingReview => 'PENDING_REVIEW',
      ContractStatus.completed => 'COMPLETED',
      ContractStatus.disputed => 'DISPUTED',
      ContractStatus.autoDisputed => 'AUTO_DISPUTED',
      ContractStatus.refunded => 'REFUNDED',
      ContractStatus.partiallySettled => 'PARTIALLY_SETTLED',
    };
  }
}
