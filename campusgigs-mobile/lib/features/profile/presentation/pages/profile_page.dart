import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../domain/entities/profile_entity.dart';
import '../../domain/entities/review_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/user_avatar_widget.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../contract/data/models/contract_model.dart';
import '../../../contract/domain/entities/contract_entity.dart';
import '../../domain/entities/report_entity.dart';

final class ProfilePage extends StatelessWidget {
  final String userId;

  const ProfilePage({
    required this.userId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProfileBloc>(
      create: (_) => GetIt.I<ProfileBloc>()..add(ProfileLoadRequested(userId)),
      child: _ProfileView(userId: userId),
    );
  }
}

final class _ProfileView extends StatelessWidget {
  final String userId;

  const _ProfileView({required this.userId});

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
        final contentState = switch (state) {
          ProfileSuccess() => state,
          ProfileLoading() when state.previous is ProfileSuccess =>
            state.previous as ProfileSuccess,
          ProfileFailure() when state.previous is ProfileSuccess =>
            state.previous as ProfileSuccess,
          ReportSubmitting() when state.previous is ProfileSuccess =>
            state.previous as ProfileSuccess,
          ReportSubmitted() when state.previous is ProfileSuccess =>
            state.previous as ProfileSuccess,
          ReportFailed() when state.previous is ProfileSuccess =>
            state.previous as ProfileSuccess,
          _ => null,
        };

        return LoadingOverlay(
          isLoading: state is ProfileLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Profile'),
              leading: IconButton(
                onPressed: () => context.go(RouteConstants.dashboard),
                icon: const Icon(Icons.arrow_back),
              ),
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
                          .add(ProfileLoadRequested(userId)),
                    ),
                  );
                }

                if (contentState == null) {
                  return const SizedBox.shrink();
                }

                final authState = context.read<AuthBloc>().state;
                final currentUserId =
                    authState is AuthAuthenticated ? authState.user.id : '';
                return _ProfileContent(
                  profile: contentState.profile,
                  width: width,
                  padding: padding,
                  isSelf: currentUserId == contentState.profile.id,
                  failure: state is ProfileFailure ? state.failure : null,
                  onRetry: () => context
                      .read<ProfileBloc>()
                      .add(ProfileLoadRequested(userId)),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

final class _ProfileContent extends StatelessWidget {
  final ProfileEntity profile;
  final double width;
  final double padding;
  final Failure? failure;
  final VoidCallback onRetry;
  final bool isSelf;

  const _ProfileContent({
    required this.profile,
    required this.width,
    required this.padding,
    required this.failure,
    required this.onRetry,
    required this.isSelf,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = width > 600;
    final isAdmin = _isAdmin(context.watch<AuthBloc>().state);
    final sections = <Widget>[
      if (failure != null) ApiErrorWidget(failure: failure!, onRetry: onRetry),
      if (isAdmin)
        _ProfileSummary(profile: profile, isAdmin: true, isSelf: isSelf)
      else if (isWide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ProfileSummary(
                profile: profile,
                isAdmin: false,
                isSelf: isSelf,
              ),
            ),
            const SizedBox(width: 16),
            if (!isSelf)
              Expanded(child: _ReviewSubmissionCard(profile: profile)),
          ],
        )
      else ...[
        _ProfileSummary(profile: profile, isAdmin: false, isSelf: isSelf),
        if (!isSelf) _ReviewSubmissionCard(profile: profile),
      ],
      if (!isAdmin) _ReviewsCard(reviews: profile.reviews),
    ];

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 16),
      itemCount: sections.length,
      itemBuilder: (context, index) {
        return Padding(
          padding:
              EdgeInsets.only(bottom: index == sections.length - 1 ? 0 : 16),
          child: sections[index],
        );
      },
    );
  }

  bool _isAdmin(AuthState state) {
    return state is AuthAuthenticated &&
        state.user.roles.contains('ROLE_ADMIN');
  }
}

final class _ProfileSummary extends StatelessWidget {
  final ProfileEntity profile;
  final bool isAdmin;
  final bool isSelf;

  const _ProfileSummary({
    required this.profile,
    required this.isAdmin,
    required this.isSelf,
  });

  @override
  Widget build(BuildContext context) {
    final skills =
        profile.skillTags.isEmpty ? const ['General'] : profile.skillTags;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isAdmin)
              _AdminIdentityHeader(profile: profile)
            else
              UserAvatarWidget(
                imageUrl: profile.profilePictureUrl,
                username: profile.username,
                reputationScore: profile.reputationScore,
              ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    profile.fullName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (isSelf && !isAdmin)
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () => _showEditProfileDialog(context),
                    icon: const Icon(Icons.edit),
                  ),
                if (!isSelf && !isAdmin)
                  PopupMenuButton<String>(
                    tooltip: 'Profile actions',
                    onSelected: (value) {
                      if (value == 'report') {
                        _showReportSheet(context);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: ListTile(
                          leading: Icon(Icons.flag_outlined),
                          title: Text('Report User'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('@${profile.username}',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            if (isSelf || isAdmin)
              Text(profile.email,
                  style: Theme.of(context).textTheme.bodyMedium),
            if (!isAdmin) ...[
              const SizedBox(height: 8),
              Text(
                profile.bio.trim().isEmpty ? 'No bio yet' : profile.bio,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(
                '${profile.completedTasksCount} completed tasks',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: skills
                    .map(
                      (skill) => Chip(
                        label: Text(skill),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<ProfileBloc>(),
        child: _EditProfileDialog(profile: profile),
      ),
    );
  }

  Future<void> _showReportSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: context.read<ProfileBloc>(),
        child: _ReportUserSheet(profile: profile),
      ),
    );
  }
}

final class _ReportUserSheet extends StatefulWidget {
  final ProfileEntity profile;

  const _ReportUserSheet({required this.profile});

  @override
  State<_ReportUserSheet> createState() => _ReportUserSheetState();
}

final class _ReportUserSheetState extends State<_ReportUserSheet> {
  final _descriptionController = TextEditingController();
  ReportCategory _category = ReportCategory.spam;
  Failure? _failure;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ReportSubmitted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Report submitted. Our team will review it.'),
            ),
          );
        }
        if (state is ReportFailed) {
          setState(() => _failure = state.failure);
        }
      },
      builder: (context, state) {
        final isSubmitting = state is ReportSubmitting;
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report @${widget.profile.username}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ReportCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: ReportCategory.values
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category.displayLabel),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _category = value);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  enabled: !isSubmitting,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText: 'Describe the issue (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_failure != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _failure!.message,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isSubmitting ? null : _submit,
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.flag_outlined),
                    label: const Text('Submit Report'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _submit() {
    setState(() => _failure = null);
    context.read<ProfileBloc>().add(
          SubmitReportEvent(
            widget.profile.id,
            _category.apiName,
            _descriptionController.text,
          ),
        );
  }
}

final class _AdminIdentityHeader extends StatelessWidget {
  final ProfileEntity profile;

  const _AdminIdentityHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    final initial = profile.username.isEmpty
        ? '?'
        : profile.username.characters.first.toUpperCase();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          backgroundImage: profile.profilePictureUrl == null
              ? null
              : NetworkImage(profile.profilePictureUrl!),
          child: profile.profilePictureUrl == null ? Text(initial) : null,
        ),
        const SizedBox(width: 8),
        Text(profile.username, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}

final class _ReviewSubmissionCard extends StatefulWidget {
  final ProfileEntity profile;

  const _ReviewSubmissionCard({required this.profile});

  @override
  State<_ReviewSubmissionCard> createState() => _ReviewSubmissionCardState();
}

final class _ReviewSubmissionCardState extends State<_ReviewSubmissionCard> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  int _rating = 5;
  String? _selectedContractId;
  List<ContractEntity> _contracts = [];
  bool _loadingContracts = true;

  @override
  void initState() {
    super.initState();
    _loadContracts();
  }

  Future<void> _loadContracts() async {
    try {
      final dio = GetIt.I<DioClient>();
      final response = await dio.get<Map<String, dynamic>>(
        '$apiVersion/users/me/contracts',
      );
      final data = response.data?['data'];
      if (data is List) {
        final all = data
            .whereType<Map<String, dynamic>>()
            .map(ContractModel.fromJson)
            .where((c) =>
                c.clientId == widget.profile.id ||
                c.freelancerId == widget.profile.id)
            .toList();
        if (mounted)
          setState(() {
            _contracts = all;
            _loadingContracts = false;
          });
      } else {
        if (mounted) setState(() => _loadingContracts = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingContracts = false);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingContracts) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_contracts.isEmpty) {
      return const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Submit review',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedContractId,
                decoration: const InputDecoration(
                  labelText: 'Contract',
                  border: OutlineInputBorder(),
                ),
                items: _contracts
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.title, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedContractId = v),
                validator: (v) => v == null ? 'Select a contract' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _rating,
                decoration: const InputDecoration(
                  labelText: 'Rating',
                  border: OutlineInputBorder(),
                ),
                items: List.generate(
                    5,
                    (i) => DropdownMenuItem(
                          value: i + 1,
                          child: _Stars(rating: i + 1),
                        )),
                onChanged: (v) {
                  if (v != null) setState(() => _rating = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _commentController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Comment',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.rate_review),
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
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
          ReviewSubmitRequested(
            userId: widget.profile.id,
            params: SubmitReviewParams(
              contractId: _selectedContractId!,
              rating: _rating,
              comment: _commentController.text,
            ),
          ),
        );
    _commentController.clear();
    setState(() => _selectedContractId = null);
  }
}

final class _ReviewsCard extends StatelessWidget {
  final List<ReviewEntity> reviews;

  const _ReviewsCard({required this.reviews});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reviews', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (reviews.isEmpty)
              Text('No reviews yet.',
                  style: Theme.of(context).textTheme.bodyMedium)
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reviews.length,
                itemBuilder: (context, index) {
                  final review = reviews[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: UserAvatarWidget(
                              imageUrl: review.reviewerProfilePictureUrl,
                              username: review.reviewerUsername,
                              reputationScore: review.reviewerReputationScore,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _Stars(rating: review.rating),
                        ],
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (review.comment.trim().isNotEmpty)
                            Text(review.comment),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat.yMMMd().format(review.createdAt),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    onTap: review.reviewerUserId.isEmpty
                        ? null
                        : () => context.go(
                              RouteConstants.profile.replaceFirst(
                                ':id',
                                review.reviewerUserId,
                              ),
                            ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

const List<String> _editableSkillTags = [
  'Design',
  'Programming',
  'Writing',
  'Video',
  'Music',
  'Marketing',
  'Translation',
  'General',
];

final class _EditProfileDialog extends StatefulWidget {
  final ProfileEntity profile;

  const _EditProfileDialog({required this.profile});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

final class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _bioController;
  late Set<String> _selectedSkillTags;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.profile.username);
    _fullNameController = TextEditingController(text: widget.profile.fullName);
    _bioController = TextEditingController(text: widget.profile.bio);
    _selectedSkillTags =
        widget.profile.skillTags.where(_editableSkillTags.contains).toSet();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your username'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fullNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your full name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Skill tags',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _editableSkillTags
                      .map(
                        (skill) => FilterChip(
                          label: Text(skill),
                          selected: _selectedSkillTags.contains(skill),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedSkillTags.add(skill);
                              } else {
                                _selectedSkillTags.remove(skill);
                              }
                            });
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);
    GetIt.I<DioClient>().put<Map<String, dynamic>>(
      ApiConstants.me,
      data: {
        'username': _usernameController.text.trim(),
        'fullName': _fullNameController.text.trim(),
        'bio': _bioController.text.trim(),
        'skillTags': _selectedSkillTags.toList(growable: false),
      },
    ).then<void>((_) {
      if (!mounted) {
        return;
      }
      context.read<ProfileBloc>().add(ProfileLoadRequested(widget.profile.id));
      Navigator.of(context).pop();
    }).onError<Object>((error, stackTrace) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_messageFrom(error))),
      );
    }).whenComplete(() {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    });
  }

  String _messageFrom(Object error) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is Failure) {
        return mapped.message;
      }
      return error.message ?? 'Unable to update profile';
    }
    if (error is Failure) {
      return error.message;
    }
    return 'Unable to update profile';
  }
}

final class _Stars extends StatelessWidget {
  final int rating;

  const _Stars({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          index < rating ? Icons.star_rounded : Icons.star_border_rounded,
          color: AppColors.star,
          size: 20,
        ),
      ),
    );
  }
}
