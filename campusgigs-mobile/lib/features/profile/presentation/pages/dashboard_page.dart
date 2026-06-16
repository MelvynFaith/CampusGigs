import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../contract/domain/entities/contract_entity.dart';
import '../../../dispute/data/models/dispute_model.dart';
import '../../../dispute/domain/entities/dispute_entity.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/escrow_progress_bar.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../task/data/models/task_model.dart';
import '../../../task/domain/entities/task_entity.dart';
import '../../../task/presentation/widgets/task_card_widget.dart';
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
      return BlocProvider<_AdminDashboardCubit>(
        create: (_) => _AdminDashboardCubit(GetIt.I<DioClient>())
          ..loadOverview()
          ..loadSection(_AdminSection.users, refresh: true)
          ..loadSection(_AdminSection.disputes, refresh: true),
        child: _AdminDashboardView(currentUserId: userId),
      );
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

final class _AdminDashboardView extends StatefulWidget {
  final String currentUserId;

  const _AdminDashboardView({required this.currentUserId});

  @override
  State<_AdminDashboardView> createState() => _AdminDashboardViewState();
}

final class _AdminDashboardViewState extends State<_AdminDashboardView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  _AdminSection _section = _AdminSection.overview;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _section == _AdminSection.overview) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<_AdminDashboardCubit>().loadSection(_section);
    }
  }

  void _selectSection(_AdminSection section) {
    Navigator.of(context).maybePop();
    setState(() {
      _section = section;
      _searchController.text =
          context.read<_AdminDashboardCubit>().sectionState(section).search;
    });
    if (section == _AdminSection.overview) {
      context.read<_AdminDashboardCubit>().loadOverview();
      return;
    }
    context.read<_AdminDashboardCubit>().loadSection(section, refresh: true);
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context
          .read<_AdminDashboardCubit>()
          .searchChanged(_section, value.trim());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<_AdminDashboardCubit>().searchChanged(_section, '');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<_AdminDashboardCubit, _AdminDashboardState>(
      listener: (context, state) {
        final message = state.message;
        if (message != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
          context.read<_AdminDashboardCubit>().clearMessage();
        }
      },
      builder: (context, state) {
        final currentSectionState =
            state.sections[_section] ?? const _AdminSectionData();
        return LoadingOverlay(
          isLoading:
              state.overview.isLoading || currentSectionState.isInitialLoading,
          child: Scaffold(
            appBar: AppBar(
              title: Text(_section.title),
              actions: [
                IconButton(
                  tooltip: 'Profile',
                  onPressed: () => context.go(
                    RouteConstants.profile.replaceFirst(
                      ':id',
                      widget.currentUserId,
                    ),
                  ),
                  icon: const Icon(Icons.person_outline),
                ),
                IconButton(
                  tooltip: 'Logout',
                  onPressed: () {
                    context.read<AuthBloc>().add(const AuthLogoutRequested());
                  },
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            drawer: NavigationDrawer(
              selectedIndex: _AdminSection.values.indexOf(_section),
              onDestinationSelected: (index) {
                _selectSection(_AdminSection.values[index]);
              },
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(28, 20, 16, 12),
                  child: Text('Admin'),
                ),
                for (final section in _AdminSection.values)
                  NavigationDrawerDestination(
                    icon: Icon(section.icon),
                    label: Text(section.title),
                  ),
              ],
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final width = MediaQuery.sizeOf(context).width;
                final padding = width > 600 ? 24.0 : 16.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_section != _AdminSection.overview)
                      Padding(
                        padding: EdgeInsets.fromLTRB(padding, 12, padding, 0),
                        child: _AdminSearchBar(
                          controller: _searchController,
                          hintText: _section.searchHint,
                          hasText: _searchController.text.isNotEmpty,
                          onChanged: _onSearchChanged,
                          onClear: _clearSearch,
                        ),
                      ),
                    if (_section != _AdminSection.overview)
                      _AdminFilterChips(
                        section: _section,
                        selectedValue: currentSectionState.status,
                        onChanged: (value) => context
                            .read<_AdminDashboardCubit>()
                            .filterChanged(_section, value),
                      ),
                    Expanded(
                      child: _AdminDashboardBody(
                        section: _section,
                        state: state,
                        scrollController: _scrollController,
                        padding: padding,
                      ),
                    ),
                  ],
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

    return _DashboardPanel(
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

final class _DashboardPanel extends StatelessWidget {
  final Widget child;

  const _DashboardPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: child,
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
          _DashboardPanel(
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

    return _DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Posted tasks', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (recentTasks.isEmpty)
            const _SectionEmptyState(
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

    return _DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Gigs',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (recentContracts.isEmpty)
            const _SectionEmptyState(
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

final class _SectionEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _SectionEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.lightBlueTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Icon(icon, color: AppColors.primary, size: 40),
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

enum _AdminSection {
  overview('Overview', 'Search overview', Icons.space_dashboard_outlined),
  users('Users', 'Search username or email', Icons.people_outline),
  tasks('Tasks', 'Search task title', Icons.work_outline),
  contracts('Contracts', 'Search task title', Icons.assignment_outlined),
  disputes('Disputes', 'Search dispute reason', Icons.gavel_outlined),
  auditLogs(
      'Audit Logs', 'Search action or entity', Icons.receipt_long_outlined),
  reports('Reports', 'Search reports', Icons.insights_outlined);

  const _AdminSection(this.title, this.searchHint, this.icon);

  final String title;
  final String searchHint;
  final IconData icon;
}

final class _AdminSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _AdminSearchBar({
    required this.controller,
    required this.hintText,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: hasText
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close),
              )
            : null,
      ),
    );
  }
}

final class _AdminFilterChips extends StatelessWidget {
  final _AdminSection section;
  final String? selectedValue;
  final ValueChanged<String?> onChanged;

  const _AdminFilterChips({
    required this.section,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filters = _filtersFor(section);
    if (filters.length <= 1) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filters
            .map(
              (filter) => ChoiceChip(
                label: Text(filter.label),
                selected: selectedValue == filter.value,
                onSelected: (_) => onChanged(filter.value),
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  List<_AdminFilter> _filtersFor(_AdminSection section) {
    return switch (section) {
      _AdminSection.users => const [
          _AdminFilter('All', null),
          _AdminFilter('Active', 'ACTIVE'),
          _AdminFilter('Deactivated', 'DEACTIVATED'),
        ],
      _AdminSection.tasks => const [
          _AdminFilter('All', null),
          _AdminFilter('Open', 'OPEN'),
          _AdminFilter('In progress', 'IN_PROGRESS'),
          _AdminFilter('Review', 'PENDING_REVIEW'),
          _AdminFilter('Completed', 'COMPLETED'),
          _AdminFilter('Disputed', 'DISPUTED'),
          _AdminFilter('Auto disputed', 'AUTO_DISPUTED'),
          _AdminFilter('Cancelled', 'CANCELLED'),
          _AdminFilter('Refunded', 'REFUNDED'),
          _AdminFilter('Partial', 'PARTIALLY_SETTLED'),
        ],
      _AdminSection.contracts => const [
          _AdminFilter('All', null),
          _AdminFilter('Overdue', 'OVERDUE'),
          _AdminFilter('In progress', 'IN_PROGRESS'),
          _AdminFilter('Review', 'PENDING_REVIEW'),
          _AdminFilter('Completed', 'COMPLETED'),
          _AdminFilter('Disputed', 'DISPUTED'),
          _AdminFilter('Refunded', 'REFUNDED'),
          _AdminFilter('Partial', 'PARTIALLY_SETTLED'),
        ],
      _AdminSection.disputes => const [
          _AdminFilter('All', null),
          _AdminFilter('Raised', 'RAISED'),
          _AdminFilter('Under review', 'UNDER_REVIEW'),
          _AdminFilter('Evidence', 'EVIDENCE_COLLECTION'),
          _AdminFilter('Deliberating', 'DELIBERATING'),
          _AdminFilter('Client', 'RESOLVED_CLIENT'),
          _AdminFilter('Freelancer', 'RESOLVED_FREELANCER'),
          _AdminFilter('Partial', 'RESOLVED_PARTIAL'),
        ],
      _AdminSection.auditLogs => const [
          _AdminFilter('All', null),
          _AdminFilter('Contract', 'CONTRACT'),
          _AdminFilter('Dispute', 'DISPUTE'),
          _AdminFilter('Task', 'TASK'),
          _AdminFilter('Bid', 'BID'),
          _AdminFilter('Wallet', 'WALLET'),
        ],
      _AdminSection.reports => const [
          _AdminFilter('Pending', 'PENDING'),
          _AdminFilter('Reviewed', 'REVIEWED'),
          _AdminFilter('Dismissed', 'DISMISSED'),
        ],
      _ => const [_AdminFilter('All', null)],
    };
  }
}

final class _AdminFilter {
  final String label;
  final String? value;

  const _AdminFilter(this.label, this.value);
}

final class _AdminDashboardBody extends StatelessWidget {
  final _AdminSection section;
  final _AdminDashboardState state;
  final ScrollController scrollController;
  final double padding;

  const _AdminDashboardBody({
    required this.section,
    required this.state,
    required this.scrollController,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (section == _AdminSection.overview) {
      return _AdminOverviewSection(
        overview: state.overview,
        padding: padding,
      );
    }

    final data = state.sections[section] ?? const _AdminSectionData();
    if (data.failure != null && data.items.isEmpty) {
      return ListView(
        controller: scrollController,
        padding: EdgeInsets.all(padding),
        children: [
          ApiErrorWidget(
            failure: data.failure!,
            onRetry: () => context
                .read<_AdminDashboardCubit>()
                .loadSection(section, refresh: true),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () async => context
          .read<_AdminDashboardCubit>()
          .loadSection(section, refresh: true),
      child: ListView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          if (data.notImplemented)
            const _AdminInfoBanner(
              message: 'This admin endpoint is not implemented yet.',
            ),
          if (data.failure != null && data.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ApiErrorWidget(
                failure: data.failure!,
                onRetry: () => context
                    .read<_AdminDashboardCubit>()
                    .loadSection(section, refresh: true),
              ),
            ),
          if (data.items.isEmpty && !data.isInitialLoading)
            const _SectionEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Nothing here yet',
              message: 'Try another search or check back later.',
            )
          else
            for (final item in data.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AdminItemCard(section: section, item: item),
              ),
          if (data.isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

final class _AdminOverviewSection extends StatelessWidget {
  final _AdminOverviewData overview;
  final double padding;

  const _AdminOverviewSection({
    required this.overview,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async =>
          context.read<_AdminDashboardCubit>().loadOverview(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        children: [
          if (overview.notImplemented)
            const _AdminInfoBanner(
              message:
                  'Overview totals need admin summary endpoints on the backend.',
            ),
          if (overview.failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ApiErrorWidget(
                failure: overview.failure!,
                onRetry: () =>
                    context.read<_AdminDashboardCubit>().loadOverview(),
              ),
            ),
          Text('Platform overview', style: AppTextStyles.h1),
          const SizedBox(height: 4),
          Text('Marketplace health at a glance.', style: AppTextStyles.sub),
          const SizedBox(height: 18),
          // Money & trust → black hero panel.
          HeroPanel(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HeroEyebrow('Escrow locked', icon: Icons.shield_outlined),
                const SizedBox(height: 14),
                if (overview.totalEscrowLocked == null)
                  const Text(
                    'N/A',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  )
                else
                  MoneyText(overview.totalEscrowLocked!,
                      size: 38, color: AppColors.lime),
                const SizedBox(height: 8),
                Text(
                  'Held safely across all active contracts.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _AdminMetricCard(
                  label: 'Total users',
                  value: overview.totalUsers?.toString() ?? 'N/A',
                  icon: Icons.people_alt_rounded,
                  accent: AppColors.stProgress,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AdminMetricCard(
                  label: 'Active contracts',
                  value: overview.totalActiveContracts?.toString() ?? 'N/A',
                  icon: Icons.assignment_rounded,
                  accent: AppColors.stOpen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _AdminMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _AdminMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.accent = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return _DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.sub.copyWith(fontSize: 12.5)),
        ],
      ),
    );
  }
}

final class _AdminInfoBanner extends StatelessWidget {
  final String message;

  const _AdminInfoBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.lightBlueTint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}

final class _AdminItemCard extends StatelessWidget {
  final _AdminSection section;
  final Object item;

  const _AdminItemCard({
    required this.section,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return switch (section) {
      _AdminSection.users => _AdminUserCard(user: item as _AdminUserItem),
      _AdminSection.tasks => _AdminTaskCard(task: item as TaskEntity),
      _AdminSection.contracts =>
        _AdminContractCard(contract: item as _AdminContractItem),
      _AdminSection.disputes =>
        _AdminDisputeCard(dispute: item as DisputeEntity),
      _AdminSection.auditLogs =>
        _AdminAuditLogCard(log: item as _AdminAuditLogItem),
      _AdminSection.reports =>
        _AdminReportCard(report: item as _AdminReportItem),
      _ => const SizedBox.shrink(),
    };
  }
}

final class _MiniStat extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String value;
  final String label;

  const _MiniStat({
    required this.value,
    required this.label,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: iconColor ?? AppColors.text2),
              const SizedBox(width: 4),
            ],
            Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.sub.copyWith(fontSize: 11.5)),
      ],
    );
  }
}

final class _AdminUserCard extends StatelessWidget {
  final _AdminUserItem user;

  const _AdminUserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(
        RouteConstants.profile.replaceFirst(':id', user.id),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CgAvatar(user.displayName, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      user.email.isEmpty ? '@${user.username}' : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sub.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(user.active ? 'ACTIVE' : 'DEACTIVATED'),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.star_rounded,
                  iconColor: AppColors.star,
                  value: user.reputationScore.toStringAsFixed(1),
                  label: 'Reputation',
                ),
              ),
              Expanded(
                child: _MiniStat(
                  value: '${user.completedTasksCount}',
                  label: 'Completed',
                ),
              ),
              Expanded(
                child: _MiniStat(
                  value: user.walletBalance == null
                      ? 'N/A'
                      : '\$${user.walletBalance!.toStringAsFixed(0)}',
                  label: 'Wallet',
                ),
              ),
            ],
          ),
          if (user.active) ...[
            const SizedBox(height: 14),
            CgButton.ghost(
              label: 'Deactivate user',
              leadingIcon: Icons.block_rounded,
              small: true,
              onPressed: () =>
                  context.read<_AdminDashboardCubit>().deactivateUser(user.id),
            ),
          ],
        ],
      ),
    );
  }
}

final class _AdminTaskCard extends StatelessWidget {
  final TaskEntity task;

  const _AdminTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TaskCardWidget(
          task: task,
          onTap: () => context.go(
            RouteConstants.taskDetail.replaceFirst(':id', task.id),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () =>
                context.read<_AdminDashboardCubit>().removeTask(task.id),
            icon: const Icon(Icons.block),
            label: const Text('Remove task'),
          ),
        ),
      ],
    );
  }
}

final class _AdminContractCard extends StatelessWidget {
  final _AdminContractItem contract;

  const _AdminContractCard({required this.contract});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: r'$');
    return Card(
      color:
          contract.isOverdue ? AppColors.warning.withValues(alpha: 0.08) : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    contract.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(status: contract.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                '${contract.clientUsername} -> ${contract.freelancerUsername}'),
            const SizedBox(height: 4),
            Text(currency.format(contract.amount)),
            if (contract.deadline != null)
              Text(
                'Deadline ${DateFormat.yMMMd().add_jm().format(contract.deadline!)}',
              ),
            if (contract.isOverdue)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: StatusBadge(status: 'OVERDUE'),
              ),
            if (contract.escrowTotal > 0) ...[
              const SizedBox(height: 12),
              EscrowProgressBar(
                total: contract.escrowTotal,
                released: contract.escrowReleased,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context
                        .read<_AdminDashboardCubit>()
                        .refundContract(contract.id),
                    icon: const Icon(Icons.undo),
                    label: const Text('Refund override'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _AdminDisputeCard extends StatelessWidget {
  final DisputeEntity dispute;

  const _AdminDisputeCard({required this.dispute});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(dispute.reason),
        subtitle: Text(
          dispute.createdAt == null
              ? 'Raised date unavailable'
              : 'Raised ${DateFormat.yMMMd().add_jm().format(dispute.createdAt!)}',
        ),
        trailing: StatusBadge(status: dispute.status.apiName),
        onTap: () => context.go(
          RouteConstants.adminDispute.replaceFirst(':id', dispute.id),
        ),
      ),
    );
  }
}

final class _AdminReportCard extends StatelessWidget {
  final _AdminReportItem report;

  const _AdminReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${report.reporterUsername} reported ${report.reportedUsername}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge(status: report.status),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(status: report.categoryLabel),
                Text(DateFormat.yMMMd().add_jm().format(report.createdAt)),
              ],
            ),
            if (report.description.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(report.description),
            ],
            if (report.adminNote != null &&
                report.adminNote!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Admin note: ${report.adminNote}'),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: report.status == 'PENDING'
                    ? () => _showResolveDialog(context)
                    : null,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Resolve'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showResolveDialog(BuildContext context) {
    final cubit = context.read<_AdminDashboardCubit>();
    return showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _ReportResolveDialog(report: report),
      ),
    );
  }
}

final class _ReportResolveDialog extends StatefulWidget {
  final _AdminReportItem report;

  const _ReportResolveDialog({required this.report});

  @override
  State<_ReportResolveDialog> createState() => _ReportResolveDialogState();
}

final class _ReportResolveDialogState extends State<_ReportResolveDialog> {
  final _noteController = TextEditingController();
  String _status = 'REVIEWED';

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Resolve Report'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'REVIEWED', child: Text('Reviewed')),
                DropdownMenuItem(value: 'DISMISSED', child: Text('Dismissed')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Admin note',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Resolve'),
        ),
      ],
    );
  }

  void _submit() {
    context.read<_AdminDashboardCubit>().resolveReport(
          widget.report.id,
          _status,
          _noteController.text,
        );
    Navigator.of(context).pop();
  }
}

final class _AdminAuditLogCard extends StatelessWidget {
  final _AdminAuditLogItem log;

  const _AdminAuditLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(log.action),
        subtitle: Text('${log.actor} - ${log.entity}\n${log.details}'),
        isThreeLine: true,
        trailing: Text(DateFormat.MMMd().format(log.createdAt)),
      ),
    );
  }
}

const int _adminPageSize = 20;

final class _AdminDashboardCubit extends Cubit<_AdminDashboardState> {
  final DioClient dioClient;

  _AdminDashboardCubit(this.dioClient) : super(_AdminDashboardState.initial());

  _AdminSectionData sectionState(_AdminSection section) {
    return state.sections[section] ?? const _AdminSectionData();
  }

  Future<void> loadOverview() {
    emit(state.copyWith(overview: state.overview.copyWith(isLoading: true)));
    return dioClient
        .get<Map<String, dynamic>>(
      '$apiVersion/admin/overview',
    )
        .then<void>((response) {
      if (isClosed) {
        return;
      }
      final data = _mapFrom(response.data);
      emit(
        state.copyWith(
          overview: _AdminOverviewData(
            totalEscrowLocked: _doubleOrNull(data?['totalEscrowLocked']),
            totalUsers: _intOrNull(data?['totalUsers']),
            totalActiveContracts: _intOrNull(data?['totalActiveContracts']),
            isLoading: false,
          ),
        ),
      );
    }).onError<Object>((error, stackTrace) {
      if (isClosed) {
        return;
      }
      final missingEndpoint = _notImplemented(error);
      emit(
        state.copyWith(
          overview: state.overview.copyWith(
            isLoading: false,
            failure: missingEndpoint
                ? _AdminFailurePatch.clear
                : _AdminFailurePatch.set(_failureFrom(error)),
            notImplemented: missingEndpoint,
          ),
        ),
      );
    });
  }

  Future<void> loadSection(
    _AdminSection section, {
    bool refresh = false,
  }) async {
    if (section == _AdminSection.overview) {
      await loadOverview();
      return;
    }
    final current = sectionState(section);
    if (!refresh &&
        (current.isLoading || current.isLoadingMore || current.isLastPage)) {
      return;
    }
    final page = refresh ? 0 : current.page + 1;
    _setSection(
      section,
      current.copyWith(
        items: refresh ? const [] : current.items,
        page: refresh ? 0 : current.page,
        isLoading: refresh,
        isLoadingMore: !refresh,
        failure: _AdminFailurePatch.clear,
        notImplemented: false,
      ),
    );

    return dioClient.get<Map<String, dynamic>>(
      _pathFor(section),
      queryParameters: {
        'page': page,
        'size': _adminPageSize,
        if (current.search.isNotEmpty) 'search': current.search,
        ..._filterQuery(section, current.status),
      },
    ).then<void>((response) {
      if (isClosed) {
        return;
      }
      final items = _itemsFrom(section, response.data);
      _setSection(
        section,
        current.copyWith(
          items: refresh ? items : [...current.items, ...items],
          page: page,
          isLoading: false,
          isLoadingMore: false,
          isLastPage: _isLastPage(response.data, items.length),
          failure: _AdminFailurePatch.clear,
          notImplemented: false,
        ),
      );
    }).onError<Object>((error, stackTrace) {
      if (isClosed) {
        return;
      }
      final missingEndpoint = _notImplemented(error);
      _setSection(
        section,
        current.copyWith(
          isLoading: false,
          isLoadingMore: false,
          failure: missingEndpoint
              ? _AdminFailurePatch.clear
              : _AdminFailurePatch.set(_failureFrom(error)),
          notImplemented: missingEndpoint,
        ),
      );
    });
  }

  void searchChanged(_AdminSection section, String search) {
    final current = sectionState(section);
    if (current.search == search) {
      return;
    }
    _setSection(section, current.copyWith(search: search, isLastPage: false));
    loadSection(section, refresh: true);
  }

  void filterChanged(_AdminSection section, String? status) {
    final current = sectionState(section);
    _setSection(
      section,
      current.copyWith(status: status, isLastPage: false),
    );
    loadSection(section, refresh: true);
  }

  Future<void> deactivateUser(String userId) {
    return _runAction(
      () => dioClient.put<Map<String, dynamic>>(
        '$apiVersion/admin/users/$userId/deactivate',
      ),
      refreshSection: _AdminSection.users,
    );
  }

  Future<void> removeTask(String taskId) {
    return _runAction(
      () => dioClient.put<Map<String, dynamic>>(
        '$apiVersion/admin/tasks/$taskId/remove',
      ),
      refreshSection: _AdminSection.tasks,
    );
  }

  Future<void> refundContract(String contractId) {
    return _runAction(
      () => dioClient.post<Map<String, dynamic>>(
        '$apiVersion/admin/contracts/$contractId/refund',
      ),
      refreshSection: _AdminSection.contracts,
    );
  }

  Future<void> resolveReport(
    String reportId,
    String status,
    String adminNote,
  ) {
    return _runAction(
      () => dioClient.patch<Map<String, dynamic>>(
        '$apiVersion/admin/reports/$reportId/resolve',
        data: {
          'status': status,
          if (adminNote.trim().isNotEmpty) 'adminNote': adminNote.trim(),
        },
      ),
      refreshSection: _AdminSection.reports,
    );
  }

  void clearMessage() {
    emit(state.copyWith(message: _AdminMessagePatch.clear));
  }

  Future<void> _runAction(
    Future<Object?> Function() action, {
    required _AdminSection refreshSection,
  }) {
    return action().then<void>((_) async {
      if (isClosed) {
        return;
      }
      emit(state.copyWith(message: 'Action completed'));
      await loadSection(refreshSection, refresh: true);
    }).onError<Object>((error, stackTrace) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          message: _notImplemented(error)
              ? 'Not implemented'
              : _failureFrom(error).message,
        ),
      );
    });
  }

  void _setSection(_AdminSection section, _AdminSectionData data) {
    emit(
      state.copyWith(
        sections: {
          ...state.sections,
          section: data,
        },
      ),
    );
  }

  String _pathFor(_AdminSection section) {
    return switch (section) {
      _AdminSection.users => '$apiVersion/admin/users',
      _AdminSection.tasks => '$apiVersion/admin/tasks',
      _AdminSection.contracts => '$apiVersion/admin/contracts',
      _AdminSection.disputes => '$apiVersion/admin/disputes',
      _AdminSection.auditLogs => '$apiVersion/admin/audit-logs',
      _AdminSection.reports => '$apiVersion/admin/reports',
      _AdminSection.overview => '$apiVersion/admin/overview',
    };
  }

  Map<String, Object?> _filterQuery(_AdminSection section, String? filter) {
    if (filter == null) {
      return const {};
    }
    return switch (section) {
      _AdminSection.users => {'active': filter == 'ACTIVE'},
      _AdminSection.contracts when filter == 'OVERDUE' => {'overdue': true},
      _AdminSection.contracts => {'status': filter},
      _AdminSection.tasks => {'status': filter},
      _AdminSection.disputes => {'status': filter},
      _AdminSection.auditLogs => {'entityType': filter},
      _AdminSection.reports => {'status': filter},
      _ => const {},
    };
  }

  List<Object> _itemsFrom(_AdminSection section, Map<String, dynamic>? body) {
    return _listFrom(body)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .map((json) => switch (section) {
              _AdminSection.users => _AdminUserItem.fromJson(json),
              _AdminSection.tasks => TaskModel.fromJson(json),
              _AdminSection.contracts => _AdminContractItem.fromJson(json),
              _AdminSection.disputes => DisputeModel.fromJson(json),
              _AdminSection.auditLogs => _AdminAuditLogItem.fromJson(json),
              _AdminSection.reports => _AdminReportItem.fromJson(json),
              _AdminSection.overview => null,
            })
        .whereType<Object>()
        .toList(growable: false);
  }
}

final class _AdminDashboardState {
  final _AdminOverviewData overview;
  final Map<_AdminSection, _AdminSectionData> sections;
  final String? message;

  const _AdminDashboardState({
    required this.overview,
    required this.sections,
    this.message,
  });

  factory _AdminDashboardState.initial() {
    return const _AdminDashboardState(
      overview: _AdminOverviewData(),
      sections: {
        _AdminSection.users: _AdminSectionData(),
        _AdminSection.tasks: _AdminSectionData(),
        _AdminSection.contracts: _AdminSectionData(),
        _AdminSection.disputes: _AdminSectionData(),
        _AdminSection.auditLogs: _AdminSectionData(),
        _AdminSection.reports: _AdminSectionData(),
      },
    );
  }

  _AdminDashboardState copyWith({
    _AdminOverviewData? overview,
    Map<_AdminSection, _AdminSectionData>? sections,
    Object? message = _AdminMessagePatch.keep,
  }) {
    return _AdminDashboardState(
      overview: overview ?? this.overview,
      sections: sections ?? this.sections,
      message: _nextMessage(message),
    );
  }

  String? _nextMessage(Object? value) {
    if (value == _AdminMessagePatch.keep) {
      return message;
    }
    if (value == _AdminMessagePatch.clear) {
      return null;
    }
    return value?.toString();
  }
}

final class _AdminOverviewData {
  final double? totalEscrowLocked;
  final int? totalUsers;
  final int? totalActiveContracts;
  final bool isLoading;
  final bool notImplemented;
  final Failure? failure;

  const _AdminOverviewData({
    this.totalEscrowLocked,
    this.totalUsers,
    this.totalActiveContracts,
    this.isLoading = false,
    this.notImplemented = false,
    this.failure,
  });

  _AdminOverviewData copyWith({
    double? totalEscrowLocked,
    int? totalUsers,
    int? totalActiveContracts,
    bool? isLoading,
    bool? notImplemented,
    Object? failure = _AdminFailurePatch.keep,
  }) {
    return _AdminOverviewData(
      totalEscrowLocked: totalEscrowLocked ?? this.totalEscrowLocked,
      totalUsers: totalUsers ?? this.totalUsers,
      totalActiveContracts: totalActiveContracts ?? this.totalActiveContracts,
      isLoading: isLoading ?? this.isLoading,
      notImplemented: notImplemented ?? this.notImplemented,
      failure: _nextFailure(failure, this.failure),
    );
  }
}

final class _AdminSectionData {
  final List<Object> items;
  final int page;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isLastPage;
  final bool notImplemented;
  final String search;
  final String? status;
  final Failure? failure;

  const _AdminSectionData({
    this.items = const [],
    this.page = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isLastPage = false,
    this.notImplemented = false,
    this.search = '',
    this.status,
    this.failure,
  });

  bool get isInitialLoading => isLoading && items.isEmpty;

  _AdminSectionData copyWith({
    List<Object>? items,
    int? page,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLastPage,
    bool? notImplemented,
    String? search,
    Object? status = _AdminStatusPatch.keep,
    Object? failure = _AdminFailurePatch.keep,
  }) {
    return _AdminSectionData(
      items: items ?? this.items,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLastPage: isLastPage ?? this.isLastPage,
      notImplemented: notImplemented ?? this.notImplemented,
      search: search ?? this.search,
      status:
          status == _AdminStatusPatch.keep ? this.status : status as String?,
      failure: _nextFailure(failure, this.failure),
    );
  }
}

Failure? _nextFailure(Object? failure, [Failure? current]) {
  if (failure == _AdminFailurePatch.keep) {
    return current;
  }
  if (failure == _AdminFailurePatch.clear) {
    return null;
  }
  if (failure is Failure) {
    return failure;
  }
  return current;
}

enum _AdminFailurePatch {
  keep,
  clear;

  static Failure set(Failure failure) => failure;
}

enum _AdminMessagePatch {
  keep,
  clear;
}

enum _AdminStatusPatch {
  keep;
}

final class _AdminUserItem {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final double reputationScore;
  final int completedTasksCount;
  final double? walletBalance;
  final bool active;

  const _AdminUserItem({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.reputationScore,
    required this.completedTasksCount,
    required this.walletBalance,
    required this.active,
  });

  factory _AdminUserItem.fromJson(Map<String, dynamic> json) {
    return _AdminUserItem(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? 'User').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      reputationScore: _doubleFrom(json['reputationScore'], 0),
      completedTasksCount: _intFrom(
        json['completedTasksCount'] ?? json['totalCompletedTasks'],
        0,
      ),
      walletBalance: _doubleOrNull(
        json['walletBalance'] ?? json['availableBalance'],
      ),
      active: (json['active'] ?? json['isActive']) != false,
    );
  }

  String get displayName => fullName.trim().isEmpty ? username : fullName;
}

final class _AdminContractItem {
  final String id;
  final String title;
  final String clientUsername;
  final String freelancerUsername;
  final String status;
  final double amount;
  final DateTime? deadline;
  final bool overdue;
  final double escrowTotal;
  final double escrowReleased;

  const _AdminContractItem({
    required this.id,
    required this.title,
    required this.clientUsername,
    required this.freelancerUsername,
    required this.status,
    required this.amount,
    required this.deadline,
    required this.overdue,
    required this.escrowTotal,
    required this.escrowReleased,
  });

  factory _AdminContractItem.fromJson(Map<String, dynamic> json) {
    return _AdminContractItem(
      id: (json['id'] ?? json['contractId'] ?? '').toString(),
      title: (json['taskTitle'] ?? json['title'] ?? 'Contract').toString(),
      clientUsername: (json['clientUsername'] ?? 'Client').toString(),
      freelancerUsername:
          (json['freelancerUsername'] ?? 'Freelancer').toString(),
      status: (json['status'] ?? 'IN_PROGRESS').toString(),
      amount: _doubleFrom(
        json['agreedAmount'] ?? json['escrowTotal'] ?? json['totalAmount'],
        0,
      ),
      deadline: DateTime.tryParse((json['deadline'] ?? '').toString()),
      overdue: json['overdue'] == true,
      escrowTotal: _doubleFrom(json['escrowTotal'], 0),
      escrowReleased: _doubleFrom(json['escrowReleased'], 0),
    );
  }

  bool get isOverdue =>
      overdue ||
      (deadline != null &&
          deadline!.isBefore(DateTime.now()) &&
          (status == 'IN_PROGRESS' || status == 'ACTIVE'));
}

final class _AdminAuditLogItem {
  final String actor;
  final String action;
  final String entity;
  final String details;
  final DateTime createdAt;

  const _AdminAuditLogItem({
    required this.actor,
    required this.action,
    required this.entity,
    required this.details,
    required this.createdAt,
  });

  factory _AdminAuditLogItem.fromJson(Map<String, dynamic> json) {
    return _AdminAuditLogItem(
      actor: (json['actor'] ?? json['actorUsername'] ?? 'System').toString(),
      action: (json['action'] ?? 'AUDIT').toString(),
      entity: (json['entity'] ?? json['entityType'] ?? '').toString(),
      details: (json['details'] ?? json['message'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

final class _AdminReportItem {
  final String id;
  final String reporterUsername;
  final String reportedUsername;
  final String category;
  final String description;
  final String status;
  final DateTime createdAt;
  final String? adminNote;

  const _AdminReportItem({
    required this.id,
    required this.reporterUsername,
    required this.reportedUsername,
    required this.category,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.adminNote,
  });

  factory _AdminReportItem.fromJson(Map<String, dynamic> json) {
    return _AdminReportItem(
      id: (json['id'] ?? '').toString(),
      reporterUsername: (json['reporterUsername'] ?? 'Reporter').toString(),
      reportedUsername: (json['reportedUsername'] ?? 'Reported').toString(),
      category: (json['category'] ?? 'OTHER').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      adminNote: json['adminNote']?.toString(),
    );
  }

  String get categoryLabel {
    return switch (category) {
      'SPAM' => 'Spam',
      'FRAUD' => 'Fraud',
      'HARASSMENT' => 'Harassment',
      'FAKE_PROFILE' => 'Fake Profile',
      _ => 'Other',
    };
  }
}

List<dynamic> _listFrom(Map<String, dynamic>? body) {
  final data = body?['data'] ?? body;
  if (data is List) {
    return data;
  }
  if (data is Map) {
    final content = data['content'] ??
        data['items'] ??
        data['users'] ??
        data['tasks'] ??
        data['contracts'] ??
        data['disputes'] ??
        data['auditLogs'] ??
        data['logs'] ??
        data['reports'];
    if (content is List) {
      return content;
    }
  }
  return const [];
}

Map<String, dynamic>? _mapFrom(Map<String, dynamic>? body) {
  final data = body?['data'] ?? body;
  if (data is Map) {
    return Map<String, dynamic>.from(data);
  }
  return null;
}

bool _isLastPage(Map<String, dynamic>? body, int received) {
  final data = body?['data'] ?? body;
  if (data is Map) {
    final last = data['last'];
    if (last is bool) {
      return last;
    }
    final totalPages = data['totalPages'];
    final number = data['number'];
    if (totalPages is num && number is num) {
      return number + 1 >= totalPages;
    }
  }
  return received < _adminPageSize;
}

bool _notImplemented(Object error) {
  if (error is DioException) {
    final code = error.response?.statusCode;
    return code == 404 || code == 405;
  }
  return false;
}

Failure _failureFrom(Object error) {
  if (error is DioException) {
    final mapped = error.error;
    if (mapped is Failure) {
      return mapped;
    }
    return NetworkFailure(error.message ?? 'Admin request failed');
  }
  return NetworkFailure('Admin request failed');
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

double? _doubleOrNull(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int? _intOrNull(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '');
}
