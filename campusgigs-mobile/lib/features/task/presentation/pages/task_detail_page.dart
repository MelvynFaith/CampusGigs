import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../bid/domain/entities/bid_entity.dart';
import '../../../bid/domain/repositories/bid_repository.dart';
import '../../../bid/presentation/bloc/bid_bloc.dart';
import '../../../bid/presentation/bloc/bid_event.dart';
import '../../../bid/presentation/bloc/bid_state.dart';
import '../../../bid/presentation/widgets/bid_card_widget.dart';
import '../../../profile/presentation/widgets/user_avatar_widget.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../domain/entities/task_entity.dart';
import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../bloc/task_state.dart';

final class TaskDetailPage extends StatelessWidget {
  final String taskId;

  const TaskDetailPage({
    required this.taskId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TaskBloc>(
          create: (_) =>
              GetIt.I<TaskBloc>()..add(TaskDetailLoadRequested(taskId)),
        ),
        BlocProvider<BidBloc>(
          create: (_) => GetIt.I<BidBloc>(),
        ),
        BlocProvider<_BidSelectionCubit>(
          create: (_) => _BidSelectionCubit(GetIt.I<DioClient>()),
        ),
        BlocProvider<_TaskContractLookupCubit>(
          create: (_) => _TaskContractLookupCubit(GetIt.I<DioClient>()),
        ),
        BlocProvider<_BidEditCubit>(
          create: (_) => _BidEditCubit(GetIt.I<DioClient>()),
        ),
      ],
      child: _TaskDetailView(taskId: taskId),
    );
  }
}

final class _TaskDetailView extends StatefulWidget {
  final String taskId;

  const _TaskDetailView({required this.taskId});

  @override
  State<_TaskDetailView> createState() => _TaskDetailViewState();
}

final class _TaskDetailViewState extends State<_TaskDetailView> {
  @override
  void initState() {
    super.initState();
    _connectSse();
  }

  Future<void> _connectSse() async {
    final token = await GetIt.I<FlutterSecureStorage>().read(
      key: AuthInterceptor.accessTokenKey,
    );
    if (!mounted || token == null || token.isEmpty) {
      return;
    }
    context.read<TaskBloc>().add(
          TaskSseConnectRequested(taskId: widget.taskId, jwt: token),
        );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TaskBloc, TaskState>(
          listener: (context, state) {
            if (state is TaskFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
            }
          },
        ),
        BlocListener<BidBloc, BidState>(
          listener: (context, state) {
            if (state is BidFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
            } else if (state is BidSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Bid submitted')),
              );
              context
                  .read<TaskBloc>()
                  .add(TaskDetailLoadRequested(widget.taskId));
            }
          },
        ),
        BlocListener<_BidSelectionCubit, _BidSelectionState>(
          listener: (context, state) {
            switch (state) {
              case _BidSelectionFailure():
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.failure.message)),
                );
              case _BidSelectionSuccess():
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bid selected')),
                );
                context
                    .read<TaskBloc>()
                    .add(TaskDetailLoadRequested(widget.taskId));
              default:
                break;
            }
          },
        ),
        BlocListener<_TaskContractLookupCubit, _TaskContractLookupState>(
          listener: (context, state) {
            switch (state) {
              case _TaskContractLookupSuccess():
                context.push(
                  RouteConstants.contract.replaceFirst(
                    ':id',
                    state.contractId,
                  ),
                );
              case _TaskContractLookupFailure():
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.failure.message)),
                );
              default:
                break;
            }
          },
        ),
        BlocListener<_BidEditCubit, _BidEditState>(
          listener: (context, state) {
            switch (state) {
              case _BidEditSuccess():
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bid updated')),
                );
                context
                    .read<TaskBloc>()
                    .add(TaskDetailLoadRequested(widget.taskId));
              case _BidEditFailure():
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.failure.message)),
                );
              default:
                break;
            }
          },
        ),
      ],
      child: BlocBuilder<TaskBloc, TaskState>(
        builder: (context, taskState) {
          return BlocBuilder<BidBloc, BidState>(
            builder: (context, bidState) {
              return BlocBuilder<_BidSelectionCubit, _BidSelectionState>(
                builder: (context, selectionState) {
                  return BlocBuilder<_TaskContractLookupCubit,
                      _TaskContractLookupState>(
                    builder: (context, contractLookupState) {
                      return LoadingOverlay(
                        isLoading: taskState is TaskLoading ||
                            bidState is BidLoading ||
                            selectionState is _BidSelectionLoading ||
                            contractLookupState is _TaskContractLookupLoading,
                        child: Scaffold(
                          appBar: AppBar(
                            title: const Text('Gig details'),
                            centerTitle: true,
                            leading: IconButton(
                              onPressed: () => context.canPop()
                                  ? context.pop()
                                  : context.go(RouteConstants.tasks),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                          body: switch (taskState) {
                            TaskDetailSuccess() =>
                              _DetailContent(task: taskState.task),
                            TaskFailure() => Padding(
                                padding: const EdgeInsets.all(20),
                                child: ApiErrorWidget(
                                  failure: taskState.failure,
                                  onRetry: () => context.read<TaskBloc>().add(
                                        TaskDetailLoadRequested(widget.taskId),
                                      ),
                                ),
                              ),
                            _ => const SizedBox.shrink(),
                          },
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

final class _DetailContent extends StatelessWidget {
  final TaskEntity task;

  const _DetailContent({required this.task});

  @override
  Widget build(BuildContext context) {
    final bids = [...task.bids]..sort((a, b) => b.score.compareTo(a.score));
    final roles = _rolesOf(context);
    final isClient = roles.contains('ROLE_CLIENT');
    final isFreelancer = roles.contains('ROLE_FREELANCER');
    final isOpen = task.status == TaskStatus.open;
    final myId = _userIdOf(context);
    BidEntity? myBid;
    for (final bid in task.bids) {
      if (bid.freelancerId == myId && bid.status == 'SUBMITTED') {
        myBid = bid;
        break;
      }
    }
    final canViewContract = (isClient || isFreelancer) &&
        (task.status == TaskStatus.inProgress ||
            task.status == TaskStatus.pendingReview ||
            task.status == TaskStatus.disputed ||
            task.status == TaskStatus.autoDisputed);
    final isOwner = myId == task.clientId;
    final budgetValue = task.budget > 0 ? task.budget : task.budgetMax;
    final durationDays = task.deadline.difference(task.createdAt).inDays;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(
          children: [
            AppChip(task.category, tiny: true),
            const SizedBox(width: 8),
            StatusPill(task.status),
          ],
        ),
        const SizedBox(height: 14),
        Hero(
          tag: 'task-${task.id}',
          child: Material(
            color: Colors.transparent,
            child: Text(task.title, style: AppTextStyles.h1),
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          onTap: task.clientId.isEmpty
              ? null
              : () => context.push(
                    RouteConstants.profile.replaceFirst(':id', task.clientId),
                  ),
          child: Row(
            children: [
              Expanded(
                child: UserAvatarWidget(
                  imageUrl: null,
                  username: task.clientName,
                  reputationScore: task.clientReputation,
                ),
              ),
              Text(
                'Posted ${_ago(durationDays, task)}',
                style: AppTextStyles.micro.copyWith(color: AppColors.text3),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: AppColors.text3),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _MetaTile(
                label: 'BUDGET',
                child: MoneyText(budgetValue, size: 24),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _MetaTile(
                label: 'MAX REVISIONS',
                child: Row(
                  children: [
                    const Icon(Icons.refresh_rounded, size: 19),
                    const SizedBox(width: 8),
                    Text(
                      '${task.maxRevisions}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Description', style: AppTextStyles.h2),
        const SizedBox(height: 9),
        Text(
          task.description,
          style: AppTextStyles.body.copyWith(height: 1.55),
        ),
        if (task.isMilestoneBased && task.milestones.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Milestones', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < task.milestones.length; i++) ...[
                  if (i > 0) const Divider(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.milestones[i].title,
                          style: AppTextStyles.body,
                        ),
                      ),
                      Text(
                        '${task.milestones[i].percentage}%',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Text('Bids', style: AppTextStyles.h2),
            const SizedBox(width: 6),
            Text(
              '· ${isOwner ? bids.length : task.bidCount}',
              style: AppTextStyles.h2.copyWith(color: AppColors.text3),
            ),
            const Spacer(),
            const Icon(Icons.auto_awesome_rounded,
                size: 14, color: AppColors.limeDeep),
            const SizedBox(width: 5),
            Text(
              'Ranked by match',
              style: AppTextStyles.micro,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Score = 40% price · 35% reputation · 25% completion rate',
          style: AppTextStyles.sub.copyWith(fontSize: 12),
        ),
        const SizedBox(height: 14),
        if (bids.isEmpty)
          _EmptyBids(isOwner: isOwner, bidCount: task.bidCount)
        else
          for (final bid in bids)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BidCardWidget(
                bid: bid,
                isShortlisted: bid.status == 'SHORTLISTED',
                onSelect: isOwner && isOpen
                    ? () => context
                        .read<_BidSelectionCubit>()
                        .selectBid(taskId: task.id, bidId: bid.id)
                    : null,
              ),
            ),
        const SizedBox(height: 8),
        if (isFreelancer && isOpen)
          CgButton.lime(
            label: myBid == null ? 'Place your bid' : 'Edit your bid',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => _showBidSheet(context, task, existingBid: myBid),
          ),
        if (!isOpen && canViewContract)
          CgButton.ink(
            label: 'View contract',
            trailingIcon: Icons.assignment_outlined,
            onPressed: () =>
                context.read<_TaskContractLookupCubit>().loadForTask(task.id),
          ),
        if (isOwner && isOpen) ...[
          const SizedBox(height: 12),
          CgButton.ghost(
            label: 'Cancel task',
            leadingIcon: Icons.cancel_outlined,
            onPressed: () => _cancelTask(context, task.id),
          ),
        ],
      ],
    );
  }

  String _ago(int durationDays, TaskEntity task) {
    final days = DateTime.now().difference(task.createdAt).inDays;
    if (days <= 0) return 'today';
    if (days == 1) return 'yesterday';
    return '${days}d ago';
  }

  List<String> _rolesOf(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    return authState is AuthAuthenticated
        ? authState.user.roles
        : const <String>[];
  }

  String _userIdOf(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    return authState is AuthAuthenticated ? authState.user.id : '';
  }

  void _showBidSheet(
    BuildContext context,
    TaskEntity task, {
    BidEntity? existingBid,
  }) {
    final bidBloc = context.read<BidBloc>();
    final editCubit = context.read<_BidEditCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return _BidSheet(
          taskTitle: task.title,
          taskBidCount: task.bidCount,
          budgetMin: task.budgetMin,
          budgetMax: task.budgetMax,
          title: existingBid == null ? 'Place a bid' : 'Edit bid',
          initialAmount: existingBid?.amount,
          initialProposal: existingBid?.proposal,
          initialDays: existingBid?.estimatedDays,
          onSubmit: (amount, proposal, days) {
            if (existingBid == null) {
              bidBloc.add(
                BidSubmitRequested(
                  SubmitBidParams(
                    taskId: task.id,
                    amount: amount,
                    proposal: proposal,
                    estimatedDays: days,
                  ),
                ),
              );
            } else {
              editCubit.updateBid(
                taskId: task.id,
                bidId: existingBid.id,
                amount: amount,
                proposal: proposal,
                estimatedDays: days,
              );
            }
          },
        );
      },
    );
  }

  void _cancelTask(BuildContext context, String taskId) {
    GetIt.I<DioClient>()
        .put<Map<String, dynamic>>('${ApiConstants.tasks}/$taskId/cancel')
        .then<void>((_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task cancelled')),
        );
        context.read<TaskBloc>().add(TaskDetailLoadRequested(taskId));
      }
    }).onError<Object>((error, _) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to cancel task')),
        );
      }
    });
  }
}

final class _MetaTile extends StatelessWidget {
  final String label;
  final Widget child;

  const _MetaTile({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.eyebrow),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

final class _EmptyBids extends StatelessWidget {
  final bool isOwner;
  final int bidCount;

  const _EmptyBids({required this.isOwner, required this.bidCount});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(20),
            ),
            child:
                const Icon(Icons.inbox_outlined, color: AppColors.ink, size: 42),
          ),
          const SizedBox(height: 12),
          Text(
            isOwner || bidCount == 0 ? 'No bids yet' : 'Bids are private',
            style: AppTextStyles.cardTitle,
          ),
          const SizedBox(height: 4),
          Text(
            isOwner
                ? 'Submitted bids will appear here ranked by score.'
                : 'Only the client sees every bid. Yours will appear here.',
            style: AppTextStyles.sub,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

final class _BidSheet extends StatefulWidget {
  final String taskTitle;
  final int taskBidCount;
  final double budgetMin;
  final double budgetMax;
  final String title;
  final double? initialAmount;
  final String? initialProposal;
  final int? initialDays;
  final void Function(double amount, String proposal, int days) onSubmit;

  const _BidSheet({
    required this.taskTitle,
    required this.taskBidCount,
    required this.budgetMin,
    required this.budgetMax,
    required this.title,
    required this.onSubmit,
    this.initialAmount,
    this.initialProposal,
    this.initialDays,
  });

  @override
  State<_BidSheet> createState() => _BidSheetState();
}

final class _BidSheetState extends State<_BidSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _proposalController;
  int _days = 3;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.initialAmount == null
          ? ''
          : widget.initialAmount!.toStringAsFixed(0),
    );
    _proposalController =
        TextEditingController(text: widget.initialProposal ?? '');
    _days = widget.initialDays ?? 3;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _proposalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, inset + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(widget.title, style: AppTextStyles.h2),
              const SizedBox(height: 14),
              // Gig context chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.work_outline_rounded,
                          size: 19, color: AppColors.lime),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.taskTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Budget \$${widget.budgetMin.toStringAsFixed(0)}–\$${widget.budgetMax.toStringAsFixed(0)} · ${widget.taskBidCount} bids',
                            style: AppTextStyles.sub.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Your bid amount', style: AppTextStyles.cardTitle),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(
                  prefixText: r'$  ',
                  prefixStyle: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                  hintText: '0',
                ),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Enter a valid amount';
                  }
                  if (amount < widget.budgetMin || amount > widget.budgetMax) {
                    return 'Must be \$${widget.budgetMin.toStringAsFixed(0)}–\$${widget.budgetMax.toStringAsFixed(0)}';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 14, color: AppColors.limeDeep),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Lower bids score higher on price.',
                      style: AppTextStyles.sub.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Estimated delivery', style: AppTextStyles.cardTitle),
              const SizedBox(height: 8),
              AppCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Row(
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '$_days ',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: _days == 1 ? 'day' : 'days',
                          style: AppTextStyles.sub,
                        ),
                      ]),
                    ),
                    const Spacer(),
                    _StepperBtn(
                      icon: Icons.remove_rounded,
                      filled: false,
                      onTap: () => setState(
                          () => _days = _days > 1 ? _days - 1 : 1),
                    ),
                    const SizedBox(width: 8),
                    _StepperBtn(
                      icon: Icons.add_rounded,
                      filled: true,
                      onTap: () => setState(() => _days += 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Proposal', style: AppTextStyles.cardTitle),
              const SizedBox(height: 8),
              TextFormField(
                controller: _proposalController,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Why are you the right fit for this gig?',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your proposal';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              CgButton.lime(
                label: 'Submit bid',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    widget.onSubmit(
      double.parse(_amountController.text),
      _proposalController.text.trim(),
      _days,
    );
    Navigator.of(context).pop();
  }
}

final class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  const _StepperBtn({
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: filled ? AppColors.ink : AppColors.paper,
          borderRadius: BorderRadius.circular(12),
          border: filled ? null : Border.all(color: AppColors.line, width: 1.5),
        ),
        child: Icon(icon,
            size: 20, color: filled ? Colors.white : AppColors.text2),
      ),
    );
  }
}

sealed class _BidSelectionState {
  const _BidSelectionState();
}

final class _BidSelectionInitial extends _BidSelectionState {
  const _BidSelectionInitial();
}

final class _BidSelectionLoading extends _BidSelectionState {
  const _BidSelectionLoading();
}

final class _BidSelectionSuccess extends _BidSelectionState {
  const _BidSelectionSuccess();
}

final class _BidSelectionFailure extends _BidSelectionState {
  final Failure failure;

  const _BidSelectionFailure(this.failure);
}

final class _BidSelectionCubit extends Cubit<_BidSelectionState> {
  final DioClient dioClient;

  _BidSelectionCubit(this.dioClient) : super(const _BidSelectionInitial());

  void selectBid({
    required String taskId,
    required String bidId,
  }) {
    emit(const _BidSelectionLoading());
    dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/select-bid',
      data: {'bidId': bidId},
    ).then<void>((_) {
      if (!isClosed) {
        emit(const _BidSelectionSuccess());
      }
    }).onError<Object>((error, stackTrace) {
      if (!isClosed) {
        emit(_BidSelectionFailure(_failureFrom(error)));
      }
    });
  }

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }
      return NetworkFailure(error.message ?? 'Unable to select bid');
    }
    return NetworkFailure('Unable to select bid');
  }
}

sealed class _TaskContractLookupState {
  const _TaskContractLookupState();
}

final class _TaskContractLookupInitial extends _TaskContractLookupState {
  const _TaskContractLookupInitial();
}

final class _TaskContractLookupLoading extends _TaskContractLookupState {
  const _TaskContractLookupLoading();
}

final class _TaskContractLookupSuccess extends _TaskContractLookupState {
  final String contractId;

  const _TaskContractLookupSuccess(this.contractId);
}

final class _TaskContractLookupFailure extends _TaskContractLookupState {
  final Failure failure;

  const _TaskContractLookupFailure(this.failure);
}

final class _TaskContractLookupCubit extends Cubit<_TaskContractLookupState> {
  final DioClient dioClient;

  _TaskContractLookupCubit(this.dioClient)
      : super(const _TaskContractLookupInitial());

  void loadForTask(String taskId) {
    emit(const _TaskContractLookupLoading());
    dioClient
        .get<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/contract',
    )
        .then<void>((response) {
      final contractId = _contractIdFrom(response.data);
      if (contractId == null || contractId.isEmpty) {
        emit(_TaskContractLookupFailure(
          NotFoundFailure('No contract found for this task'),
        ));
        return;
      }
      emit(_TaskContractLookupSuccess(contractId));
    }).onError<Object>((error, stackTrace) {
      if (!isClosed) {
        emit(_TaskContractLookupFailure(_failureFrom(error)));
      }
    });
  }

  String? _contractIdFrom(Map<String, dynamic>? body) {
    final data = body?['data'] ?? body;
    if (data is Map<String, dynamic>) {
      return (data['id'] ?? data['contractId'])?.toString();
    }
    return null;
  }

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }
      return NetworkFailure(error.message ?? 'Unable to load contract');
    }
    return NetworkFailure('Unable to load contract');
  }
}

sealed class _BidEditState {
  const _BidEditState();
}

final class _BidEditInitial extends _BidEditState {
  const _BidEditInitial();
}

final class _BidEditLoading extends _BidEditState {
  const _BidEditLoading();
}

final class _BidEditSuccess extends _BidEditState {
  const _BidEditSuccess();
}

final class _BidEditFailure extends _BidEditState {
  final Failure failure;

  const _BidEditFailure(this.failure);
}

final class _BidEditCubit extends Cubit<_BidEditState> {
  final DioClient dioClient;

  _BidEditCubit(this.dioClient) : super(const _BidEditInitial());

  void updateBid({
    required String taskId,
    required String bidId,
    required double amount,
    required String proposal,
    required int estimatedDays,
  }) {
    emit(const _BidEditLoading());
    dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId/bids/$bidId',
      data: {
        'amount': amount,
        'proposal': proposal,
        'estimatedDays': estimatedDays,
      },
    ).then<void>((_) {
      if (!isClosed) {
        emit(const _BidEditSuccess());
      }
    }).onError<Object>((error, stackTrace) {
      if (!isClosed) {
        emit(_BidEditFailure(_failureFrom(error)));
      }
    });
  }

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }
      return NetworkFailure(error.message ?? 'Unable to update bid');
    }
    return NetworkFailure('Unable to update bid');
  }
}
