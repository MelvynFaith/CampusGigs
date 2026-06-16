import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/remote_attachment_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../task/data/models/task_model.dart';
import '../../../task/domain/entities/task_entity.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/entities/evidence_entity.dart';
import '../../domain/repositories/dispute_repository.dart';
import '../bloc/admin_bloc.dart';
import '../bloc/admin_event.dart';
import '../bloc/admin_state.dart';

final class AdminDisputePage extends StatelessWidget {
  final String disputeId;

  const AdminDisputePage({
    required this.disputeId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AdminBloc>(
      create: (_) =>
          GetIt.I<AdminBloc>()..add(AdminDisputeLoadRequested(disputeId)),
      child: _AdminDisputeView(disputeId: disputeId),
    );
  }
}

final class _AdminDisputeView extends StatelessWidget {
  final String disputeId;

  const _AdminDisputeView({required this.disputeId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminBloc, AdminState>(
      listener: (context, state) {
        if (state is AdminFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure.message)),
          );
        }
      },
      buildWhen: (previous, current) => previous != current,
      builder: (context, state) {
        final previous = switch (state) {
          AdminSuccess() => state.dispute,
          AdminLoading() => state.previous,
          AdminFailure() => state.previous,
          _ => null,
        };

        return LoadingOverlay(
          isLoading: state is AdminLoading,
          child: Scaffold(
            appBar: AppBar(
              title: Text(previous?.reason ?? 'Admin Dispute'),
              leading: IconButton(
                onPressed: () => context.go(RouteConstants.dashboard),
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final width = MediaQuery.sizeOf(context).width;
                final horizontalPadding = width > 600 ? 24.0 : 16.0;

                if (state is AdminFailure && previous == null) {
                  return Padding(
                    padding: EdgeInsets.all(horizontalPadding),
                    child: ApiErrorWidget(
                      failure: state.failure,
                      onRetry: () => context
                          .read<AdminBloc>()
                          .add(AdminDisputeLoadRequested(disputeId)),
                    ),
                  );
                }

                if (previous != null) {
                  return _AdminDisputeContent(
                    dispute: previous,
                    failure: state is AdminFailure ? state.failure : null,
                    width: width,
                    horizontalPadding: horizontalPadding,
                    onRetry: () => context
                        .read<AdminBloc>()
                        .add(AdminDisputeLoadRequested(disputeId)),
                  );
                }

                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        );
      },
    );
  }
}

final class _AdminDisputeContent extends StatefulWidget {
  final DisputeEntity dispute;
  final Failure? failure;
  final double width;
  final double horizontalPadding;
  final VoidCallback onRetry;

  const _AdminDisputeContent({
    required this.dispute,
    required this.failure,
    required this.width,
    required this.horizontalPadding,
    required this.onRetry,
  });

  @override
  State<_AdminDisputeContent> createState() => _AdminDisputeContentState();
}

final class _AdminDisputeContentState extends State<_AdminDisputeContent> {
  late Future<_AdminDisputeContext> _contextFuture;

  @override
  void initState() {
    super.initState();
    _contextFuture = _AdminDisputeContext.load(
      widget.dispute,
      GetIt.I<DioClient>(),
    );
  }

  @override
  void didUpdateWidget(covariant _AdminDisputeContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dispute.id != widget.dispute.id ||
        oldWidget.dispute.contractId != widget.dispute.contractId) {
      _contextFuture = _AdminDisputeContext.load(
        widget.dispute,
        GetIt.I<DioClient>(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = widget.width > 600;
    final isAdmin = _isAdmin(context.watch<AuthBloc>().state);
    final summary = _AdminSummary(dispute: widget.dispute, isAdmin: isAdmin);
    final resolutionForm = _ResolutionForm(
      disputeId: widget.dispute.id,
      enabled: widget.dispute.status == DisputeStatus.deliberating,
      initialNotes: widget.dispute.adminNotes,
    );

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: widget.horizontalPadding,
        vertical: 16,
      ),
      children: [
        if (widget.failure != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ApiErrorWidget(
              failure: widget.failure!,
              onRetry: widget.onRetry,
            ),
          ),
        if (isWide && isAdmin)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: summary),
              const SizedBox(width: 16),
              Expanded(child: resolutionForm),
            ],
          )
        else ...[
          summary,
          if (isAdmin) ...[
            const SizedBox(height: 16),
            resolutionForm,
          ],
        ],
        const SizedBox(height: 16),
        FutureBuilder<_AdminDisputeContext>(
          future: _contextFuture,
          builder: (context, snapshot) {
            final adminContext = snapshot.data;
            if (snapshot.connectionState == ConnectionState.waiting &&
                adminContext == null) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }
            return _AdminFullContext(
              dispute: widget.dispute,
              contextData: adminContext ?? const _AdminDisputeContext(),
            );
          },
        ),
      ],
    );
  }

  bool _isAdmin(AuthState state) {
    return state is AuthAuthenticated &&
        state.user.roles.contains('ROLE_ADMIN');
  }
}

final class _AdminSummary extends StatelessWidget {
  final DisputeEntity dispute;
  final bool isAdmin;

  const _AdminSummary({
    required this.dispute,
    required this.isAdmin,
  });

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
                    'Admin workflow',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(status: dispute.status.apiName),
              ],
            ),
            const SizedBox(height: 12),
            Text(dispute.reason),
            const SizedBox(height: 12),
            Text(_messageFor(dispute)),
            if (_isResolved(dispute.status)) ...[
              if (dispute.adminNotes != null &&
                  dispute.adminNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Admin notes: ${dispute.adminNotes}'),
              ],
              if (dispute.status == DisputeStatus.resolvedPartial &&
                  dispute.freelancerSettlementAmount != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Freelancer settlement: '
                  '\$${dispute.freelancerSettlementAmount!.toStringAsFixed(2)}',
                ),
              ],
            ],
            const SizedBox(height: 16),
            if (isAdmin) _AdminActions(dispute: dispute),
          ],
        ),
      ),
    );
  }

  String _messageFor(DisputeEntity dispute) {
    return switch (dispute.status) {
      DisputeStatus.raised => 'Awaiting admin assignment.',
      DisputeStatus.underReview => 'Assigned. Ready to open evidence window.',
      DisputeStatus.evidenceCollection =>
        'Evidence window is open for both parties.',
      DisputeStatus.deliberating => 'Evidence closed. Ready for resolution.',
      DisputeStatus.resolvedClient => 'Outcome: client wins.',
      DisputeStatus.resolvedFreelancer => 'Outcome: freelancer wins.',
      DisputeStatus.resolvedPartial => 'Outcome: partial settlement.',
      DisputeStatus.withdrawn => 'This dispute was withdrawn.',
      DisputeStatus.autoDisputed => 'Auto dispute awaiting admin assignment.',
    };
  }

  bool _isResolved(DisputeStatus status) {
    return status == DisputeStatus.resolvedClient ||
        status == DisputeStatus.resolvedFreelancer ||
        status == DisputeStatus.resolvedPartial;
  }
}

final class _AdminActions extends StatelessWidget {
  final DisputeEntity dispute;

  const _AdminActions({required this.dispute});

  @override
  Widget build(BuildContext context) {
    return switch (dispute.status) {
      DisputeStatus.raised => ElevatedButton.icon(
          onPressed: () => context
              .read<AdminBloc>()
              .add(AdminDisputeAssignRequested(dispute.id)),
          icon: const Icon(Icons.assignment_ind),
          label: const Text('Assign to Me'),
        ),
      DisputeStatus.underReview => ElevatedButton.icon(
          onPressed: () => context
              .read<AdminBloc>()
              .add(AdminEvidenceWindowOpenRequested(dispute.id)),
          icon: const Icon(Icons.event_available),
          label: const Text('Open Evidence Window'),
        ),
      DisputeStatus.evidenceCollection => ElevatedButton.icon(
          onPressed: () => context
              .read<AdminBloc>()
              .add(AdminDeliberationRequested(dispute.id)),
          icon: const Icon(Icons.gavel),
          label: const Text('Begin Deliberation'),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

final class _AdminFullContext extends StatelessWidget {
  final DisputeEntity dispute;
  final _AdminDisputeContext contextData;

  const _AdminFullContext({
    required this.dispute,
    required this.contextData,
  });

  @override
  Widget build(BuildContext context) {
    final contract = contextData.contract;
    final task = contextData.task;
    final raisedBy = contextData.userFor(dispute.raisedByUserId);
    final againstId = contextData.againstUserId(dispute);
    final against = againstId == null ? null : contextData.userFor(againstId);

    return Column(
      children: [
        _AdminPartiesCard(
          dispute: dispute,
          raisedBy: raisedBy,
          against: against,
          againstId: againstId,
          raisedByRole: contextData.roleFor(dispute.raisedByUserId),
          againstRole:
              againstId == null ? null : contextData.roleFor(againstId),
        ),
        const SizedBox(height: 16),
        _AdminContractCard(contract: contract, dispute: dispute),
        const SizedBox(height: 16),
        _AdminTaskCard(task: task, taskId: contract?.taskId),
        const SizedBox(height: 16),
        _AdminEvidenceSection(
          evidence: dispute.evidence,
          contextData: contextData,
        ),
      ],
    );
  }
}

final class _AdminPartiesCard extends StatelessWidget {
  final DisputeEntity dispute;
  final _AdminUserContext? raisedBy;
  final _AdminUserContext? against;
  final String? againstId;
  final String? raisedByRole;
  final String? againstRole;

  const _AdminPartiesCard({
    required this.dispute,
    required this.raisedBy,
    required this.against,
    required this.againstId,
    required this.raisedByRole,
    required this.againstRole,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Parties', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            _AdminUserLine(
              label: dispute.isAutoDisputed
                  ? 'Raised by system'
                  : 'Raised by ${raisedByRole ?? 'party'}',
              user: raisedBy,
              fallbackId: dispute.raisedByUserId,
            ),
            const SizedBox(height: 12),
            _AdminUserLine(
              label: againstRole == null ? 'Against' : 'Against $againstRole',
              user: against,
              fallbackId: againstId,
            ),
          ],
        ),
      ),
    );
  }
}

final class _AdminUserLine extends StatelessWidget {
  final String label;
  final _AdminUserContext? user;
  final String? fallbackId;

  const _AdminUserLine({
    required this.label,
    required this.user,
    required this.fallbackId,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = user?.displayName ??
        (fallbackId == systemAdminUuid ? 'System' : 'Unknown user');
    final subtitle = user == null ? fallbackId ?? 'Not available' : user!.email;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundImage: user?.profilePictureUrl == null
              ? null
              : NetworkImage(user!.profilePictureUrl!),
          child: user?.profilePictureUrl == null
              ? Text(displayName.isEmpty
                  ? '?'
                  : displayName.characters.first.toUpperCase())
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(displayName, style: Theme.of(context).textTheme.titleMedium),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (user != null) StatusBadge(status: user!.rolesLabel),
      ],
    );
  }
}

final class _AdminContractCard extends StatelessWidget {
  final _AdminContractContext? contract;
  final DisputeEntity dispute;

  const _AdminContractCard({
    required this.contract,
    required this.dispute,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: r'$');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Contract details',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (contract != null) StatusBadge(status: contract!.status),
              ],
            ),
            const SizedBox(height: 12),
            _ContextLine('Contract ID', dispute.contractId),
            if (contract == null)
              Text(
                'Contract details could not be loaded.',
                style: Theme.of(context).textTheme.bodyMedium,
              )
            else ...[
              _ContextLine('Task', contract!.title),
              _ContextLine('Task ID', contract!.taskId),
              _ContextLine('Agreed amount', currency.format(contract!.amount)),
              _ContextLine(
                'Deadline',
                contract!.deadline == null
                    ? 'Not available'
                    : DateFormat.yMMMd().add_jm().format(contract!.deadline!),
              ),
              _ContextLine(
                'Remaining revisions',
                contract!.remainingRevisions.toString(),
              ),
              _ContextLine(
                'Milestone based',
                contract!.isMilestoneBased ? 'Yes' : 'No',
              ),
              if (contract!.milestoneStatuses.isNotEmpty)
                _ContextLine(
                  'Milestone status',
                  contract!.milestoneStatuses.join(', '),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

final class _AdminTaskCard extends StatelessWidget {
  final TaskEntity? task;
  final String? taskId;

  const _AdminTaskCard({
    required this.task,
    required this.taskId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Task context',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (task != null)
                  StatusBadge(status: _taskStatus(task!.status)),
              ],
            ),
            const SizedBox(height: 12),
            if (task == null) ...[
              _ContextLine('Task ID', taskId ?? 'Not available'),
              Text(
                'Task details could not be loaded.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ] else ...[
              _ContextLine('Title', task!.title),
              _ContextLine('Category', task!.category),
              const SizedBox(height: 8),
              Text(
                task!.description,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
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

final class _ContextLine extends StatelessWidget {
  final String label;
  final String value;

  const _ContextLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

final class _ResolutionForm extends StatefulWidget {
  final String disputeId;
  final bool enabled;
  final String? initialNotes;

  const _ResolutionForm({
    required this.disputeId,
    required this.enabled,
    required this.initialNotes,
  });

  @override
  State<_ResolutionForm> createState() => _ResolutionFormState();
}

final class _ResolutionFormState extends State<_ResolutionForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  DisputeResolution _resolution = DisputeResolution.client;

  @override
  void initState() {
    super.initState();
    _notesController.text = widget.initialNotes ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final needsAmount = _resolution == DisputeResolution.partial;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resolution',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DisputeResolution>(
                initialValue: _resolution,
                decoration: const InputDecoration(
                  labelText: 'Resolution',
                  border: OutlineInputBorder(),
                ),
                items: DisputeResolution.values
                    .map(
                      (resolution) => DropdownMenuItem(
                        value: resolution,
                        child: Text(resolution.displayLabel),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _resolution = value);
                  }
                },
              ),
              if (needsAmount) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Partial amount',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (!needsAmount) {
                      return null;
                    }
                    final amount = double.tryParse(value ?? '');
                    if (amount == null || amount <= 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Admin notes',
                  border: OutlineInputBorder(),
                ),
              ),
              if (!widget.enabled) ...[
                const SizedBox(height: 12),
                Text(
                  'Resolution becomes available after evidence collection '
                  'moves to deliberation.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: widget.enabled ? _resolve : null,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Resolve Dispute'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _resolve() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    context.read<AdminBloc>().add(
          AdminDisputeResolveRequested(
            ResolveDisputeParams(
              disputeId: widget.disputeId,
              resolution: _resolution,
              partialAmount: _resolution == DisputeResolution.partial
                  ? double.parse(_amountController.text)
                  : null,
              adminNotes: _notesController.text,
            ),
          ),
        );
  }
}

final class _AdminEvidenceSection extends StatelessWidget {
  final List<EvidenceEntity> evidence;
  final _AdminDisputeContext contextData;

  const _AdminEvidenceSection({
    required this.evidence,
    required this.contextData,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('All evidence', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (evidence.isEmpty)
              Text(
                'No evidence submitted yet.',
                style: Theme.of(context).textTheme.bodyMedium,
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: evidence.length,
                itemBuilder: (context, index) {
                  final item = evidence[index];
                  final submitter = contextData.userFor(item.submittedByUserId);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.description_outlined),
                    title: Text(
                        submitter?.displayName ?? item.submittedByUsername),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_partyLabel(item.submittedByUserId)),
                        const SizedBox(height: 4),
                        Text(item.description),
                        for (final attachment in item.attachments)
                          RemoteAttachmentView(
                            downloadUrl: attachment.downloadUrl,
                            fileName: attachment.fileName,
                            contentType: attachment.contentType,
                            fileSize: attachment.fileSize,
                          ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.yMMMd().add_jm().format(item.submittedAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  String _partyLabel(String userId) {
    final contract = contextData.contract;
    if (contract == null) {
      return userId;
    }
    if (userId == contract.clientId) {
      return 'Client evidence';
    }
    if (userId == contract.freelancerId) {
      return 'Freelancer evidence';
    }
    return 'Submitted by $userId';
  }
}

final class _AdminDisputeContext {
  final _AdminContractContext? contract;
  final TaskEntity? task;
  final Map<String, _AdminUserContext> usersById;

  const _AdminDisputeContext({
    this.contract,
    this.task,
    this.usersById = const {},
  });

  static Future<_AdminDisputeContext> load(
    DisputeEntity dispute,
    DioClient dioClient,
  ) async {
    final contract = await _loadContract(dioClient, dispute.contractId);
    final task = contract == null || contract.taskId.isEmpty
        ? null
        : await _loadTask(dioClient, contract.taskId);
    final userIds = <String>{
      dispute.raisedByUserId,
      if (contract != null) ...[
        contract.clientId,
        contract.freelancerId,
      ],
    }..removeWhere((id) => id.isEmpty || id == systemAdminUuid);
    final users = <String, _AdminUserContext>{};
    await Future.wait(
      userIds.map((id) async {
        final user = await _loadUser(dioClient, id);
        if (user != null) {
          users[id] = user;
        }
      }),
    );
    return _AdminDisputeContext(
      contract: contract,
      task: task,
      usersById: users,
    );
  }

  _AdminUserContext? userFor(String id) => usersById[id];

  String? roleFor(String id) {
    final currentContract = contract;
    if (currentContract == null) {
      return null;
    }
    if (id == currentContract.clientId) {
      return 'client';
    }
    if (id == currentContract.freelancerId) {
      return 'freelancer';
    }
    return null;
  }

  String? againstUserId(DisputeEntity dispute) {
    final currentContract = contract;
    if (currentContract == null || dispute.raisedByUserId == systemAdminUuid) {
      return null;
    }
    if (dispute.raisedByUserId == currentContract.clientId) {
      return currentContract.freelancerId;
    }
    if (dispute.raisedByUserId == currentContract.freelancerId) {
      return currentContract.clientId;
    }
    return null;
  }

  static Future<_AdminContractContext?> _loadContract(
    DioClient dioClient,
    String contractId,
  ) {
    return dioClient
        .get<Map<String, dynamic>>(
      '${ApiConstants.contracts}/$contractId',
    )
        .then<_AdminContractContext?>((response) {
      final data = _dataMap(response.data);
      return data == null ? null : _AdminContractContext.fromJson(data);
    }).onError<Object>((error, stackTrace) {
      return null;
    });
  }

  static Future<TaskEntity?> _loadTask(
    DioClient dioClient,
    String taskId,
  ) {
    return dioClient
        .get<Map<String, dynamic>>(
      '${ApiConstants.tasks}/$taskId',
    )
        .then<TaskEntity?>((response) {
      final data = _dataMap(response.data);
      final taskData = data?['task'];
      final taskMap =
          taskData is Map ? Map<String, dynamic>.from(taskData) : data;
      return taskMap == null ? null : TaskModel.fromJson(taskMap);
    }).onError<Object>((error, stackTrace) {
      return null;
    });
  }

  static Future<_AdminUserContext?> _loadUser(
    DioClient dioClient,
    String userId,
  ) {
    return dioClient
        .get<Map<String, dynamic>>(
      '$apiVersion/users/$userId',
    )
        .then<_AdminUserContext?>((response) {
      final data = _dataMap(response.data);
      return data == null ? null : _AdminUserContext.fromJson(data);
    }).onError<Object>((error, stackTrace) {
      return null;
    });
  }
}

final class _AdminContractContext {
  final String id;
  final String taskId;
  final String title;
  final String clientId;
  final String freelancerId;
  final double amount;
  final String status;
  final DateTime? deadline;
  final int remainingRevisions;
  final bool isMilestoneBased;
  final List<String> milestoneStatuses;

  const _AdminContractContext({
    required this.id,
    required this.taskId,
    required this.title,
    required this.clientId,
    required this.freelancerId,
    required this.amount,
    required this.status,
    required this.deadline,
    required this.remainingRevisions,
    required this.isMilestoneBased,
    required this.milestoneStatuses,
  });

  factory _AdminContractContext.fromJson(Map<String, dynamic> json) {
    final rawMilestones = json['milestones'];
    final milestoneStatuses = rawMilestones is List
        ? rawMilestones.whereType<Map>().map((item) {
            final title = item['title']?.toString() ?? 'Milestone';
            final status = item['status']?.toString() ?? 'PENDING';
            return '$title: $status';
          }).toList(growable: false)
        : const <String>[];
    return _AdminContractContext(
      id: (json['id'] ?? json['contractId'] ?? '').toString(),
      taskId: (json['taskId'] ?? '').toString(),
      title: (json['taskTitle'] ?? json['title'] ?? 'Contract').toString(),
      clientId: (json['clientId'] ?? '').toString(),
      freelancerId: (json['freelancerId'] ?? '').toString(),
      amount: _doubleFrom(
        json['agreedAmount'] ?? json['escrowTotal'] ?? json['totalAmount'],
      ),
      status: (json['status'] ?? 'IN_PROGRESS').toString(),
      deadline: DateTime.tryParse((json['deadline'] ?? '').toString()),
      remainingRevisions: _intFrom(json['remainingRevisions']),
      isMilestoneBased:
          json['isMilestoneBased'] == true || json['milestoneBased'] == true,
      milestoneStatuses: milestoneStatuses,
    );
  }
}

final class _AdminUserContext {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final String? profilePictureUrl;
  final double reputationScore;
  final int completedTasksCount;
  final List<String> roles;

  const _AdminUserContext({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.profilePictureUrl,
    required this.reputationScore,
    required this.completedTasksCount,
    required this.roles,
  });

  factory _AdminUserContext.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList(growable: false)
        : rawRoles is Set
            ? rawRoles.map((role) => role.toString()).toList(growable: false)
            : const <String>[];

    return _AdminUserContext(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? 'User').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      reputationScore: _doubleFrom(json['reputationScore']),
      completedTasksCount: _intFrom(
        json['totalCompletedTasks'] ?? json['completedTasksCount'],
      ),
      roles: roles,
    );
  }

  String get displayName => fullName.trim().isEmpty ? username : fullName;

  String get rolesLabel {
    if (roles.isEmpty) {
      return 'USER';
    }
    return roles.first.replaceFirst('ROLE_', '');
  }
}

Map<String, dynamic>? _dataMap(Map<String, dynamic>? body) {
  final data = body?['data'] ?? body;
  if (data is Map) {
    return Map<String, dynamic>.from(data);
  }
  return null;
}

double _doubleFrom(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _intFrom(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
