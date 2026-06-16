import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/remote_attachment_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/entities/evidence_entity.dart';
import '../../domain/repositories/dispute_repository.dart';
import '../bloc/dispute_bloc.dart';
import '../bloc/dispute_event.dart';
import '../bloc/dispute_state.dart';

final class DisputePage extends StatelessWidget {
  final String disputeId;

  const DisputePage({
    required this.disputeId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DisputeBloc>(
      create: (_) =>
          GetIt.I<DisputeBloc>()..add(DisputeLoadRequested(disputeId)),
      child: _DisputeView(disputeId: disputeId),
    );
  }
}

final class _DisputeView extends StatelessWidget {
  final String disputeId;

  const _DisputeView({required this.disputeId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DisputeBloc, DisputeState>(
      listener: (context, state) {
        if (state is DisputeFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure.message)),
          );
        }
      },
      buildWhen: (previous, current) => previous != current,
      builder: (context, state) {
        final previous = switch (state) {
          DisputeSuccess() => state.dispute,
          DisputeLoading() => state.previous,
          DisputeFailure() => state.previous,
          _ => null,
        };

        return LoadingOverlay(
          isLoading: state is DisputeLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Dispute'),
              leading: IconButton(
                onPressed: () => context.go(RouteConstants.dashboard),
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final width = MediaQuery.sizeOf(context).width;
                final horizontalPadding = width > 600 ? 24.0 : 16.0;

                if (state is DisputeFailure && previous == null) {
                  return Padding(
                    padding: EdgeInsets.all(horizontalPadding),
                    child: ApiErrorWidget(
                      failure: state.failure,
                      onRetry: () => context
                          .read<DisputeBloc>()
                          .add(DisputeLoadRequested(disputeId)),
                    ),
                  );
                }

                if (previous != null) {
                  return _DisputeContent(
                    dispute: previous,
                    failure: state is DisputeFailure ? state.failure : null,
                    width: width,
                    horizontalPadding: horizontalPadding,
                    onRetry: () => context
                        .read<DisputeBloc>()
                        .add(DisputeLoadRequested(disputeId)),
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

final class _DisputeContent extends StatelessWidget {
  final DisputeEntity dispute;
  final Failure? failure;
  final double width;
  final double horizontalPadding;
  final VoidCallback onRetry;

  const _DisputeContent({
    required this.dispute,
    required this.failure,
    required this.width,
    required this.horizontalPadding,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final currentUserId = _currentUserId(context.watch<AuthBloc>().state);
    final roles = _roles(context.watch<AuthBloc>().state);
    final showEvidenceForm = dispute.status == DisputeStatus.evidenceCollection;
    final showEvidenceList =
        dispute.status == DisputeStatus.evidenceCollection ||
            dispute.status == DisputeStatus.deliberating;
    final details = _DisputeSummary(
      dispute: dispute,
      currentUserId: currentUserId,
      isAdmin: roles.contains('ROLE_ADMIN'),
    );
    final form = _EvidenceForm(disputeId: dispute.id);
    final isWide = width > 600;

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 16,
      ),
      children: [
        if (failure != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ApiErrorWidget(
              failure: failure!,
              onRetry: onRetry,
            ),
          ),
        if (isWide && showEvidenceForm)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: details),
              const SizedBox(width: 16),
              Expanded(child: form),
            ],
          )
        else ...[
          details,
          if (showEvidenceForm) ...[
            const SizedBox(height: 16),
            form,
          ],
        ],
        if (showEvidenceList) ...[
          const SizedBox(height: 16),
          _EvidenceSection(evidence: dispute.evidence),
        ],
      ],
    );
  }

  String _currentUserId(AuthState state) {
    return state is AuthAuthenticated ? state.user.id : '';
  }

  List<String> _roles(AuthState state) {
    return state is AuthAuthenticated ? state.user.roles : const [];
  }
}

final class _DisputeSummary extends StatelessWidget {
  final DisputeEntity dispute;
  final String currentUserId;
  final bool isAdmin;

  const _DisputeSummary({
    required this.dispute,
    required this.currentUserId,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final canWithdraw = dispute.canWithdraw(currentUserId);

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
                    'Dispute status',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(status: dispute.status.apiName),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              dispute.reason,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            Text(_messageFor(dispute)),
            if (dispute.status == DisputeStatus.evidenceCollection) ...[
              const SizedBox(height: 12),
              Text(_deadlineText(dispute.evidenceDeadline)),
            ],
            if (_isResolved(dispute.status)) ...[
              const SizedBox(height: 12),
              Text(_resolutionText(dispute)),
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
            const SizedBox(height: 12),
            Text(
              'Contract ${dispute.contractId}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (canWithdraw) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => context
                    .read<DisputeBloc>()
                    .add(DisputeWithdrawRequested(dispute.id)),
                icon: const Icon(Icons.undo),
                label: const Text('Withdraw'),
              ),
            ],
            if (isAdmin) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.go(
                  RouteConstants.adminDispute.replaceFirst(':id', dispute.id),
                ),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Admin Review'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _messageFor(DisputeEntity dispute) {
    return switch (dispute.status) {
      DisputeStatus.raised =>
        'Dispute raised. Waiting for admin to assign a reviewer.',
      DisputeStatus.underReview => 'An admin is reviewing your dispute.',
      DisputeStatus.evidenceCollection =>
        'Evidence collection is open for both parties.',
      DisputeStatus.deliberating =>
        'Evidence collection closed. Admin is deliberating.',
      DisputeStatus.resolvedClient ||
      DisputeStatus.resolvedFreelancer ||
      DisputeStatus.resolvedPartial =>
        'This dispute has been resolved.',
      DisputeStatus.withdrawn => 'This dispute was withdrawn.',
      DisputeStatus.autoDisputed =>
        'This dispute was raised automatically. Awaiting admin review.',
    };
  }

  String _deadlineText(DateTime? deadline) {
    if (deadline == null) {
      return 'Evidence deadline is not available.';
    }
    return 'Evidence deadline: ${deadline.toLocal()}';
  }

  String _resolutionText(DisputeEntity dispute) {
    return switch (dispute.status) {
      DisputeStatus.resolvedClient => 'Resolution outcome: client wins.',
      DisputeStatus.resolvedFreelancer =>
        'Resolution outcome: freelancer wins.',
      DisputeStatus.resolvedPartial =>
        'Resolution outcome: partial settlement.',
      _ => '',
    };
  }

  bool _isResolved(DisputeStatus status) {
    return status == DisputeStatus.resolvedClient ||
        status == DisputeStatus.resolvedFreelancer ||
        status == DisputeStatus.resolvedPartial;
  }
}

final class _EvidenceForm extends StatefulWidget {
  final String disputeId;

  const _EvidenceForm({required this.disputeId});

  @override
  State<_EvidenceForm> createState() => _EvidenceFormState();
}

final class _EvidenceFormState extends State<_EvidenceForm> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final List<AttachmentUpload> _files = [];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) {
      return;
    }
    setState(() {
      for (final file in result.files) {
        final path = file.path;
        if (path != null) {
          _files.add(AttachmentUpload(path: path, fileName: file.name));
        }
      }
    });
  }

  void _removeFile(int index) {
    setState(() => _files.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submit evidence',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Describe the evidence';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              if (_files.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (var index = 0; index < _files.length; index++)
                      Chip(
                        label: Text(
                          _files[index].fileName,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onDeleted: () => _removeFile(index),
                      ),
                  ],
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickFiles,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Attach files'),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Submit'),
                ),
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
    context.read<DisputeBloc>().add(
          DisputeEvidenceSubmitRequested(
            SubmitEvidenceParams(
              disputeId: widget.disputeId,
              description: _descriptionController.text.trim(),
              files: List.unmodifiable(_files),
            ),
          ),
        );
    _descriptionController.clear();
    setState(_files.clear);
  }
}

final class _EvidenceSection extends StatelessWidget {
  final List<EvidenceEntity> evidence;

  const _EvidenceSection({required this.evidence});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Evidence', style: Theme.of(context).textTheme.titleLarge),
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
                  return _EvidenceTile(evidence: item);
                },
              ),
          ],
        ),
      ),
    );
  }
}

final class _EvidenceTile extends StatelessWidget {
  final EvidenceEntity evidence;

  const _EvidenceTile({required this.evidence});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2, right: 12),
            child: Icon(Icons.description_outlined),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  evidence.submittedByUsername,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(evidence.description),
                for (final attachment in evidence.attachments)
                  RemoteAttachmentView(
                    downloadUrl: attachment.downloadUrl,
                    fileName: attachment.fileName,
                    contentType: attachment.contentType,
                    fileSize: attachment.fileSize,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
