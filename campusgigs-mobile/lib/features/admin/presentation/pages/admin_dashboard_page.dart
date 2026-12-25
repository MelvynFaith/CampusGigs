import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../dispute/domain/entities/dispute_entity.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/dashboard_panel.dart';
import '../../../shared/widgets/escrow_progress_bar.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/section_empty_state.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../task/domain/entities/task_entity.dart';
import '../../../task/presentation/widgets/task_card_widget.dart';
import '../../domain/entities/admin_items.dart';
import '../../domain/entities/admin_section.dart';
import '../../domain/repositories/admin_repository.dart';
import '../bloc/admin_dashboard_cubit.dart';

final class AdminDashboardPage extends StatelessWidget {
  final String currentUserId;

  const AdminDashboardPage({required this.currentUserId, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AdminDashboardCubit>(
      create: (_) =>
          AdminDashboardCubit(GetIt.I<AdminRepository>())..loadOverview(),
      child: _AdminDashboardView(currentUserId: currentUserId),
    );
  }
}

IconData _iconFor(AdminSection section) {
  return switch (section) {
    AdminSection.overview => Icons.space_dashboard_outlined,
    AdminSection.users => Icons.people_outline,
    AdminSection.tasks => Icons.work_outline,
    AdminSection.contracts => Icons.assignment_outlined,
    AdminSection.disputes => Icons.gavel_outlined,
    AdminSection.auditLogs => Icons.receipt_long_outlined,
    AdminSection.reports => Icons.insights_outlined,
  };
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
  AdminSection _section = AdminSection.overview;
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
    if (!_scrollController.hasClients || _section == AdminSection.overview) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<AdminDashboardCubit>().loadSection(_section);
    }
  }

  void _selectSection(AdminSection section) {
    Navigator.of(context).maybePop();
    setState(() {
      _section = section;
      _searchController.text =
          context.read<AdminDashboardCubit>().state.section(section).search;
    });
    if (section == AdminSection.overview) {
      context.read<AdminDashboardCubit>().loadOverview();
      return;
    }
    context.read<AdminDashboardCubit>().loadSection(section, refresh: true);
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<AdminDashboardCubit>().searchChanged(_section, value.trim());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<AdminDashboardCubit>().searchChanged(_section, '');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminDashboardCubit, AdminDashboardState>(
      listener: (context, state) {
        final message = state.message;
        if (message != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
          context.read<AdminDashboardCubit>().clearMessage();
        }
      },
      builder: (context, state) {
        final currentSectionState = state.section(_section);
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
              selectedIndex: AdminSection.values.indexOf(_section),
              onDestinationSelected: (index) {
                _selectSection(AdminSection.values[index]);
              },
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(28, 20, 16, 12),
                  child: Text('Admin'),
                ),
                for (final section in AdminSection.values)
                  NavigationDrawerDestination(
                    icon: Icon(_iconFor(section)),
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
                    if (_section != AdminSection.overview)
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
                    if (_section != AdminSection.overview)
                      _AdminFilterChips(
                        section: _section,
                        selectedValue: currentSectionState.status,
                        onChanged: (value) => context
                            .read<AdminDashboardCubit>()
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
  final AdminSection section;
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

  List<_AdminFilter> _filtersFor(AdminSection section) {
    return switch (section) {
      AdminSection.users => const [
          _AdminFilter('All', null),
          _AdminFilter('Active', 'ACTIVE'),
          _AdminFilter('Deactivated', 'DEACTIVATED'),
        ],
      AdminSection.tasks => const [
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
      AdminSection.contracts => const [
          _AdminFilter('All', null),
          _AdminFilter('Overdue', 'OVERDUE'),
          _AdminFilter('In progress', 'IN_PROGRESS'),
          _AdminFilter('Review', 'PENDING_REVIEW'),
          _AdminFilter('Completed', 'COMPLETED'),
          _AdminFilter('Disputed', 'DISPUTED'),
          _AdminFilter('Refunded', 'REFUNDED'),
          _AdminFilter('Partial', 'PARTIALLY_SETTLED'),
        ],
      AdminSection.disputes => const [
          _AdminFilter('All', null),
          _AdminFilter('Raised', 'RAISED'),
          _AdminFilter('Under review', 'UNDER_REVIEW'),
          _AdminFilter('Evidence', 'EVIDENCE_COLLECTION'),
          _AdminFilter('Deliberating', 'DELIBERATING'),
          _AdminFilter('Client', 'RESOLVED_CLIENT'),
          _AdminFilter('Freelancer', 'RESOLVED_FREELANCER'),
          _AdminFilter('Partial', 'RESOLVED_PARTIAL'),
        ],
      AdminSection.auditLogs => const [
          _AdminFilter('All', null),
          _AdminFilter('Contract', 'CONTRACT'),
          _AdminFilter('Dispute', 'DISPUTE'),
          _AdminFilter('Task', 'TASK'),
          _AdminFilter('Bid', 'BID'),
          _AdminFilter('Wallet', 'WALLET'),
        ],
      AdminSection.reports => const [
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
  final AdminSection section;
  final AdminDashboardState state;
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
    if (section == AdminSection.overview) {
      return _AdminOverviewSection(
        overview: state.overview,
        padding: padding,
      );
    }

    final data = state.section(section);
    if (data.failure != null && data.items.isEmpty) {
      return ListView(
        controller: scrollController,
        padding: EdgeInsets.all(padding),
        children: [
          ApiErrorWidget(
            failure: data.failure!,
            onRetry: () => context
                .read<AdminDashboardCubit>()
                .loadSection(section, refresh: true),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () async => context
          .read<AdminDashboardCubit>()
          .loadSection(section, refresh: true),
      child: ListView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          if (data.failure != null && data.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ApiErrorWidget(
                failure: data.failure!,
                onRetry: () => context
                    .read<AdminDashboardCubit>()
                    .loadSection(section, refresh: true),
              ),
            ),
          if (data.items.isEmpty && !data.isInitialLoading)
            const SectionEmptyState(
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
  final AdminOverviewData overview;
  final double padding;

  const _AdminOverviewSection({
    required this.overview,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => context.read<AdminDashboardCubit>().loadOverview(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        children: [
          if (overview.failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ApiErrorWidget(
                failure: overview.failure!,
                onRetry: () =>
                    context.read<AdminDashboardCubit>().loadOverview(),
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
                if (overview.totals == null)
                  const Text(
                    'N/A',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  )
                else
                  MoneyText(overview.totals!.totalEscrowLocked,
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
                  value: overview.totals?.totalUsers.toString() ?? 'N/A',
                  icon: Icons.people_alt_rounded,
                  accent: AppColors.stProgress,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AdminMetricCard(
                  label: 'Active contracts',
                  value:
                      overview.totals?.totalActiveContracts.toString() ?? 'N/A',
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
    return DashboardPanel(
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

final class _AdminItemCard extends StatelessWidget {
  final AdminSection section;
  final Object item;

  const _AdminItemCard({
    required this.section,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return switch (section) {
      AdminSection.users => _AdminUserCard(user: item as AdminUserItem),
      AdminSection.tasks => _AdminTaskCard(task: item as TaskEntity),
      AdminSection.contracts =>
        _AdminContractCard(contract: item as AdminContractItem),
      AdminSection.disputes =>
        _AdminDisputeCard(dispute: item as DisputeEntity),
      AdminSection.auditLogs =>
        _AdminAuditLogCard(log: item as AdminAuditLogItem),
      AdminSection.reports => _AdminReportCard(report: item as AdminReportItem),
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
  final AdminUserItem user;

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
                  context.read<AdminDashboardCubit>().deactivateUser(user.id),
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
                context.read<AdminDashboardCubit>().removeTask(task.id),
            icon: const Icon(Icons.block),
            label: const Text('Remove task'),
          ),
        ),
      ],
    );
  }
}

final class _AdminContractCard extends StatelessWidget {
  final AdminContractItem contract;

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
                        .read<AdminDashboardCubit>()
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
  final AdminReportItem report;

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
    final cubit = context.read<AdminDashboardCubit>();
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
  final AdminReportItem report;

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
    context.read<AdminDashboardCubit>().resolveReport(
          widget.report.id,
          _status,
          _noteController.text,
        );
    Navigator.of(context).pop();
  }
}

final class _AdminAuditLogCard extends StatelessWidget {
  final AdminAuditLogItem log;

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
