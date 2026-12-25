import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../chat/presentation/widgets/chat_entry_button.dart';
import '../../../dispute/domain/repositories/dispute_repository.dart';
import '../../../dispute/presentation/bloc/dispute_bloc.dart';
import '../../../dispute/presentation/bloc/dispute_event.dart';
import '../../../dispute/presentation/bloc/dispute_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/escrow_progress_bar.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/remote_attachment_view.dart';
import '../../application/usecases/accept_milestone_usecase.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/entities/milestone_entity.dart';
import '../bloc/contract_bloc.dart';
import '../bloc/contract_event.dart';
import '../bloc/contract_state.dart';
import '../widgets/milestone_tracker_widget.dart';

final class ActiveContractPage extends StatelessWidget {
  final String contractId;

  const ActiveContractPage({
    required this.contractId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ContractBloc>(
          create: (_) =>
              GetIt.I<ContractBloc>()..add(ContractLoadRequested(contractId)),
        ),
        BlocProvider<DisputeBloc>(
          create: (_) => GetIt.I<DisputeBloc>(),
        ),
        BlocProvider<_ContractDisputeLookupCubit>(
          create: (_) => _ContractDisputeLookupCubit(GetIt.I<DioClient>()),
        ),
      ],
      child: _ActiveContractView(contractId: contractId),
    );
  }
}

final class _ActiveContractView extends StatelessWidget {
  final String contractId;

  const _ActiveContractView({required this.contractId});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ContractBloc, ContractState>(
          listener: (context, state) {
            if (state is ContractFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
            }
          },
        ),
        BlocListener<DisputeBloc, DisputeState>(
          listener: (context, state) {
            if (state is DisputeFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
            } else if (state is DisputeSuccess) {
              context.go(
                RouteConstants.dispute.replaceFirst(':id', state.dispute.id),
              );
            }
          },
        ),
        BlocListener<_ContractDisputeLookupCubit, _ContractDisputeLookupState>(
          listener: (context, state) {
            switch (state) {
              case _ContractDisputeLookupSuccess():
                context.go(state.route);
              case _ContractDisputeLookupFailure():
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.failure.message)),
                );
              default:
                break;
            }
          },
        ),
      ],
      child: BlocBuilder<ContractBloc, ContractState>(
        builder: (context, contractState) {
          return BlocBuilder<DisputeBloc, DisputeState>(
            builder: (context, disputeState) {
              return BlocBuilder<_ContractDisputeLookupCubit,
                  _ContractDisputeLookupState>(
                builder: (context, lookupState) {
                  return LoadingOverlay(
                    isLoading: contractState is ContractLoading ||
                        disputeState is DisputeLoading ||
                        lookupState is _ContractDisputeLookupLoading,
                    child: Scaffold(
                      appBar: AppBar(
                        title: const Text('Active Contract'),
                        leading: IconButton(
                          onPressed: () => context.go(RouteConstants.dashboard),
                          icon: const Icon(Icons.arrow_back),
                        ),
                      ),
                      body: switch (contractState) {
                        ContractSuccess() =>
                          _ContractContent(contract: contractState.contract),
                        ContractFailure() => Padding(
                            padding: const EdgeInsets.all(16),
                            child: ApiErrorWidget(
                              failure: contractState.failure,
                              onRetry: () => context
                                  .read<ContractBloc>()
                                  .add(ContractLoadRequested(contractId)),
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
      ),
    );
  }
}

final class _ContractContent extends StatelessWidget {
  final ContractEntity contract;

  const _ContractContent({required this.contract});

  @override
  Widget build(BuildContext context) {
    final roles = _rolesFrom(context.watch<AuthBloc>().state);
    final isClient = roles.contains('ROLE_CLIENT');
    final isFreelancer = roles.contains('ROLE_FREELANCER');
    final isAdmin = roles.contains('ROLE_ADMIN');
    final isActive = contract.status == ContractStatus.active;
    final isPendingReview = contract.status == ContractStatus.pendingReview ||
        contract.status == ContractStatus.delivered;
    final isDisputed = contract.status == ContractStatus.disputed ||
        contract.status == ContractStatus.autoDisputed;
    final isTerminal = contract.status == ContractStatus.completed ||
        contract.status == ContractStatus.refunded ||
        contract.status == ContractStatus.partiallySettled;
    final hasDeliveredMilestone = contract.isMilestoneBased &&
        contract.milestones.any((m) => m.status == MilestoneStatus.delivered);
    final canDispute = (isClient || isFreelancer) &&
        (isPendingReview || (isActive && hasDeliveredMilestone));

    final released = _releasedAmount(contract);
    final held = (contract.escrowTotal - released).clamp(0, double.infinity);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Row(
          children: [
            StatusPill(contract.status),
          ],
        ),
        const SizedBox(height: 14),
        Text(contract.title, style: AppTextStyles.h1),
        const SizedBox(height: 18),
        // Escrow black hero panel
        HeroPanel(
          padding: const EdgeInsets.all(20),
          circleCorner: Alignment.bottomRight,
          circleOpacity: 0.1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const HeroEyebrow('In escrow', icon: Icons.shield_outlined),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 13,
                          color: Colors.white.withValues(alpha: 0.55)),
                      const SizedBox(width: 5),
                      Text(
                        'Protected',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(held, size: 36, color: Colors.white),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'held · \$${released.toStringAsFixed(0)} released',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              EscrowProgressBar(
                total: contract.escrowTotal,
                released: released,
                dark: true,
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: AppChip(
                  '${contract.remainingRevisions} revisions left',
                  tiny: true,
                  background: Colors.white.withValues(alpha: 0.12),
                  foreground: Colors.white,
                ),
              ),
            ],
          ),
        ),
        if (contract.status != ContractStatus.active &&
            _stateMessage(contract.status).isNotEmpty) ...[
          const SizedBox(height: 14),
          _InfoNote(message: _stateMessage(contract.status)),
        ],
        if (contract.deliveryAttachments.isNotEmpty ||
            (contract.deliveryNotes != null &&
                contract.deliveryNotes!.trim().isNotEmpty)) ...[
          const SizedBox(height: 22),
          Text('Proof of work', style: AppTextStyles.h2),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (contract.deliveryNotes != null &&
                    contract.deliveryNotes!.trim().isNotEmpty) ...[
                  Text(contract.deliveryNotes!.trim(),
                      style: AppTextStyles.body),
                  if (contract.deliveryAttachments.isNotEmpty)
                    const SizedBox(height: 12),
                ],
                for (final a in contract.deliveryAttachments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: RemoteAttachmentView(
                      downloadUrl: a.downloadUrl,
                      fileName: a.fileName,
                      contentType: a.contentType,
                      fileSize: a.fileSize,
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (contract.isMilestoneBased && !isDisputed && !isTerminal) ...[
          const SizedBox(height: 22),
          Text('Milestones', style: AppTextStyles.h2),
          const SizedBox(height: 14),
          MilestoneTrackerWidget(
            milestones: contract.milestones,
            escrowTotal: contract.escrowTotal,
            onDeliverMilestone: isFreelancer && isActive
                ? (m) => _deliverMilestone(context, m)
                : null,
            onAcceptMilestone:
                isClient ? (m) => _acceptMilestone(context, m) : null,
            onRequestRevision:
                isClient ? () => _requestRevision(context) : null,
          ),
        ],
        const SizedBox(height: 22),
        if (isFreelancer && isActive && !contract.isMilestoneBased) ...[
          CgButton.lime(
            label: 'Deliver work',
            trailingIcon: Icons.upload_rounded,
            onPressed: () => _deliverWithNotes(context, contract.id),
          ),
          const SizedBox(height: 12),
        ],
        if (isClient && isPendingReview && !contract.isMilestoneBased) ...[
          Row(
            children: [
              Expanded(
                child: CgButton.lime(
                  label: 'Accept & release',
                  onPressed: () => context.read<ContractBloc>().add(
                        ContractAcceptDeliveryRequested(contract.id),
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CgButton.ghost(
                  label: 'Request revision',
                  onPressed: () => _requestRevision(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (isFreelancer && isPendingReview)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _InfoNote(message: 'Waiting for client review.'),
          ),
        if (isDisputed) ...[
          CgButton.ink(
            label: 'View dispute',
            trailingIcon: Icons.gavel_rounded,
            onPressed: () => context
                .read<_ContractDisputeLookupCubit>()
                .loadForContract(contract.id),
          ),
          const SizedBox(height: 12),
        ],
        if (isAdmin && isDisputed) ...[
          CgButton.ghost(
            label: 'Admin review',
            onPressed: () => context
                .read<_ContractDisputeLookupCubit>()
                .loadAdminForContract(contract.id),
          ),
          const SizedBox(height: 12),
        ],
        if (canDispute) ...[
          CgButton.ghost(
            label: 'Raise a dispute',
            leadingIcon: Icons.flag_outlined,
            onPressed: () => _raiseDispute(context, contract.id),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            ChatEntryButton(
              contractId: contract.id,
              taskId: contract.taskId,
              title: contract.title,
            ),
          ],
        ),
      ],
    );
  }

  double _releasedAmount(ContractEntity contract) {
    if (!contract.isMilestoneBased) {
      return contract.escrowReleased;
    }
    final acceptedPercentage = contract.milestones
        .where((m) => m.status == MilestoneStatus.accepted)
        .fold<int>(0, (sum, m) => sum + m.percentage);
    return contract.escrowTotal * acceptedPercentage / 100;
  }

  void _acceptMilestone(BuildContext context, MilestoneEntity milestone) {
    context.read<ContractBloc>().add(
          ContractMilestoneAcceptRequested(
            AcceptMilestoneParams(
              contractId: contract.id,
              milestoneId: milestone.id,
            ),
          ),
        );
  }

  List<String> _rolesFrom(AuthState state) {
    return state is AuthAuthenticated ? state.user.roles : const [];
  }

  String _stateMessage(ContractStatus status) {
    return switch (status) {
      ContractStatus.active => '',
      ContractStatus.delivered ||
      ContractStatus.pendingReview =>
        'Delivery submitted. Waiting for client review.',
      ContractStatus.disputed ||
      ContractStatus.autoDisputed =>
        'This contract is under dispute. Awaiting admin resolution.',
      ContractStatus.completed => 'This contract has been completed.',
      ContractStatus.refunded => 'This contract was refunded to the client.',
      ContractStatus.partiallySettled =>
        'This contract was partially settled by an admin.',
    };
  }

  Future<void> _requestRevision(BuildContext context) async {
    final reason = await _askReason(context, 'Request revision');
    if (reason == null || !context.mounted) return;
    context
        .read<ContractBloc>()
        .add(ContractRevisionRequested(contract.id, reason));
  }

  Future<void> _raiseDispute(BuildContext context, String contractId) async {
    final reason = await _askReason(context, 'Raise Dispute');
    if (reason == null || !context.mounted) return;
    context.read<DisputeBloc>().add(
          DisputeRaiseRequested(
            RaiseDisputeParams(contractId: contractId, reason: reason),
          ),
        );
  }

  Future<String?> _askReason(BuildContext context, String title) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReasonDialog(title: title),
    );
    return reason == null || reason.isEmpty ? null : reason;
  }

  void _deliverMilestone(BuildContext context, MilestoneEntity milestone) {
    _showDeliveryProofSheet(context, contract.id);
  }

  void _deliverWithNotes(BuildContext context, String contractId) {
    _showDeliveryProofSheet(context, contractId);
  }

  void _showDeliveryProofSheet(BuildContext context, String contractId) {
    final bloc = context.read<ContractBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DeliveryProofSheet(
        onSubmit: (notes, files) => bloc.add(
          ContractMarkDeliveredWithNotesRequested(
            contractId: contractId,
            notes: notes,
            files: files,
          ),
        ),
      ),
    );
  }
}

final class _ReasonDialog extends StatefulWidget {
  final String title;

  const _ReasonDialog({required this.title});

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

final class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(labelText: 'Reason'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

/// Proof-of-work delivery sheet: optional notes + real file attachments
/// (images, PDFs, docs) — same upload mechanism as chat and dispute evidence.
final class _DeliveryProofSheet extends StatefulWidget {
  final void Function(String notes, List<AttachmentUpload> files) onSubmit;

  const _DeliveryProofSheet({required this.onSubmit});

  @override
  State<_DeliveryProofSheet> createState() => _DeliveryProofSheetState();
}

final class _DeliveryProofSheetState extends State<_DeliveryProofSheet> {
  final _notesController = TextEditingController();
  final _files = <AttachmentUpload>[];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) return;
    setState(() {
      for (final file in result.files) {
        final path = file.path;
        if (path != null) {
          _files.add(AttachmentUpload(path: path, fileName: file.name));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, inset + 20),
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
          Text('Submit proof of work', style: AppTextStyles.h2),
          const SizedBox(height: 4),
          Text(
            'Attach your deliverables and add a note for the client.',
            style: AppTextStyles.sub,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Delivery notes'),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _files.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.insert_drive_file_outlined,
                        size: 18, color: AppColors.text2),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _files[i].fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(fontSize: 13),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _files.removeAt(i)),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.text3),
                    ),
                  ],
                ),
              ),
            ),
          CgButton.ghost(
            label: 'Add files',
            leadingIcon: Icons.attach_file_rounded,
            onPressed: _pickFiles,
          ),
          const SizedBox(height: 12),
          CgButton.lime(
            label: 'Submit delivery',
            trailingIcon: Icons.upload_rounded,
            onPressed: () {
              widget.onSubmit(_notesController.text.trim(), List.of(_files));
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

final class _InfoNote extends StatelessWidget {
  final String message;

  const _InfoNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: AppColors.text2),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: AppTextStyles.sub),
          ),
        ],
      ),
    );
  }
}

sealed class _ContractDisputeLookupState {
  const _ContractDisputeLookupState();
}

final class _ContractDisputeLookupInitial extends _ContractDisputeLookupState {
  const _ContractDisputeLookupInitial();
}

final class _ContractDisputeLookupLoading extends _ContractDisputeLookupState {
  const _ContractDisputeLookupLoading();
}

final class _ContractDisputeLookupSuccess extends _ContractDisputeLookupState {
  final String route;

  const _ContractDisputeLookupSuccess(this.route);
}

final class _ContractDisputeLookupFailure extends _ContractDisputeLookupState {
  final Failure failure;

  const _ContractDisputeLookupFailure(this.failure);
}

final class _ContractDisputeLookupCubit
    extends Cubit<_ContractDisputeLookupState> {
  final DioClient dioClient;

  _ContractDisputeLookupCubit(this.dioClient)
      : super(const _ContractDisputeLookupInitial());

  void loadForContract(String contractId) {
    _load(contractId, admin: false);
  }

  void loadAdminForContract(String contractId) {
    _load(contractId, admin: true);
  }

  void _load(String contractId, {required bool admin}) {
    emit(const _ContractDisputeLookupLoading());
    dioClient.get<Map<String, dynamic>>(
      ApiConstants.disputes,
      queryParameters: {'contractId': contractId},
    ).then<void>((response) {
      final disputeId = _disputeIdFrom(response.data);
      if (disputeId == null || disputeId.isEmpty) {
        emit(_ContractDisputeLookupFailure(
          NotFoundFailure('No dispute found for this contract'),
        ));
        return;
      }
      final route =
          (admin ? RouteConstants.adminDispute : RouteConstants.dispute)
              .replaceFirst(':id', disputeId);
      emit(_ContractDisputeLookupSuccess(route));
    }).onError<Object>((error, stackTrace) {
      if (!isClosed) {
        emit(_ContractDisputeLookupFailure(_failureFrom(error)));
      }
    });
  }

  String? _disputeIdFrom(Map<String, dynamic>? body) {
    final data = body?['data'] ?? body;
    if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is Map) {
        return (first['id'] ?? first['disputeId'])?.toString();
      }
    }
    if (data is Map<String, dynamic>) {
      final list = data['content'] ?? data['items'] ?? data['disputes'];
      if (list is List && list.isNotEmpty) {
        final first = list.first;
        if (first is Map) {
          return (first['id'] ?? first['disputeId'])?.toString();
        }
      }
      return (data['id'] ?? data['disputeId'])?.toString();
    }
    return null;
  }

  Failure _failureFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped;
      }
      return NetworkFailure(error.message ?? 'Unable to load dispute');
    }
    return NetworkFailure('Unable to load dispute');
  }
}
