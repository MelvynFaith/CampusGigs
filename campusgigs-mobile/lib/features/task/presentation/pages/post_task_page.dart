import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../bloc/task_state.dart';

final class PostTaskPage extends StatelessWidget {
  const PostTaskPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TaskBloc>(
      create: (_) => GetIt.I<TaskBloc>(),
      child: const _PostTaskView(),
    );
  }
}

final class _PostTaskView extends StatefulWidget {
  const _PostTaskView();

  @override
  State<_PostTaskView> createState() => _PostTaskViewState();
}

final class _PostTaskViewState extends State<_PostTaskView> {
  static const _categories = [
    'Design',
    'Programming',
    'Writing',
    'Video',
    'Music',
    'Marketing',
    'Translation',
    'Other',
  ];
  static const _minMilestones = 2;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _category = 'Design';
  final _budgetMin = TextEditingController();
  final _budgetMax = TextEditingController();
  final _maxRevisions = TextEditingController(text: '3');
  final _deadlineDays = TextEditingController(text: '7');
  bool _milestoneBased = false;

  final _milestones =
      <({TextEditingController title, TextEditingController percentage})>[];

  void _addMilestone() {
    setState(() {
      _milestones.add((
        title: TextEditingController(),
        percentage: TextEditingController(),
      ));
    });
  }

  void _ensureMinMilestones() {
    while (_milestones.length < _minMilestones) {
      _milestones.add((
        title: TextEditingController(),
        percentage: TextEditingController(),
      ));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _budgetMin.dispose();
    _budgetMax.dispose();
    _maxRevisions.dispose();
    _deadlineDays.dispose();
    for (final m in _milestones) {
      m.title.dispose();
      m.percentage.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TaskBloc, TaskState>(
      listener: (context, state) {
        if (state is TaskCreateSuccess) {
          context.go(RouteConstants.tasks);
        } else if (state is TaskFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure.message)),
          );
        }
      },
      builder: (context, state) {
        final total = _milestonePercentageTotal();
        final fullyAllocated = total == 100;

        return LoadingOverlay(
          isLoading: state is TaskLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Post a gig'),
              centerTitle: true,
              leading: IconButton(
                onPressed: () => context.go(RouteConstants.tasks),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            bottomNavigationBar: _BottomBar(
              child: CgButton.ink(
                label: 'Post gig',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => _submit(context),
              ),
            ),
            body: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (state is TaskFailure) ...[
                    ApiErrorWidget(
                      failure: state.failure,
                      onRetry: () => _submit(context),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text('Describe the work', style: AppTextStyles.h1),
                  const SizedBox(height: 4),
                  Text(
                    'Students bid on your gig — you pick who to hire.',
                    style: AppTextStyles.sub,
                  ),
                  const SizedBox(height: 20),
                  _Label('Title'),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Design a slide deck for my thesis',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 16),
                  _Label('Category'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _categories)
                        AppChip(
                          c,
                          selected: _category == c,
                          onTap: () => setState(() => _category = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Label('Description'),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      hintText: 'What needs doing, deliverables, deadline…',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Label('Min budget'),
                            TextFormField(
                              controller: _budgetMin,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              decoration: const InputDecoration(
                                  prefixText: r'$ ', hintText: '0'),
                              validator: _budgetMinValidator,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Label('Max budget'),
                            TextFormField(
                              controller: _budgetMax,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              decoration: const InputDecoration(
                                  prefixText: r'$ ', hintText: '0'),
                              validator: _budgetMaxValidator,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Label('Max revisions'),
                            TextFormField(
                              controller: _maxRevisions,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(hintText: '3'),
                              validator: _required,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Label('Duration (days)'),
                            TextFormField(
                              controller: _deadlineDays,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(hintText: '7'),
                              validator: (value) {
                                final days = int.tryParse(value ?? '');
                                if (days == null || days < 1) {
                                  return 'Min 1 day';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Milestone-based',
                                  style: AppTextStyles.cardTitle),
                              const SizedBox(height: 2),
                              Text('Release escrow in stages',
                                  style: AppTextStyles.sub.copyWith(fontSize: 12)),
                            ],
                          ),
                        ),
                        Switch(
                          value: _milestoneBased,
                          activeTrackColor: AppColors.lime,
                          onChanged: (value) {
                            setState(() {
                              _milestoneBased = value;
                              if (value) _ensureMinMilestones();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_milestoneBased) ...[
                    const SizedBox(height: 14),
                    for (var i = 0; i < _milestones.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _MilestoneRow(
                          index: i + 1,
                          title: _milestones[i].title,
                          percentage: _milestones[i].percentage,
                          canRemove: _milestones.length > _minMilestones,
                          onChanged: () => setState(() {}),
                          onRemove: () => setState(() {
                            _milestones[i].title.dispose();
                            _milestones[i].percentage.dispose();
                            _milestones.removeAt(i);
                          }),
                        ),
                      ),
                    _AddMilestoneButton(onTap: _addMilestone),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          fullyAllocated
                              ? '✓ Fully allocated'
                              : 'Allocate to 100%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: fullyAllocated
                                ? AppColors.stDone
                                : AppColors.stDispute,
                          ),
                        ),
                        Text(
                          '$total% / 100%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (total / 100).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.line,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          total > 100
                              ? AppColors.stDispute
                              : (fullyAllocated
                                  ? AppColors.stDone
                                  : AppColors.limeDeep),
                        ),
                      ),
                    ),
                    if (total > 100) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Over-allocated by ${total - 100}%',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.stDispute,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _budgetMinValidator(String? value) {
    final min = double.tryParse((value ?? '').trim());
    if (min == null || min <= 0) return 'Enter a budget > 0';
    return null;
  }

  String? _budgetMaxValidator(String? value) {
    final max = double.tryParse((value ?? '').trim());
    if (max == null || max <= 0) return 'Enter a budget > 0';
    final min = double.tryParse(_budgetMin.text.trim());
    if (min != null && max <= min) return 'Max must exceed min';
    return null;
  }

  int _milestonePercentageTotal() {
    return _milestones.fold<int>(
      0,
      (sum, m) => sum + (int.tryParse(m.percentage.text.trim()) ?? 0),
    );
  }

  void _submit(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;

    if (_milestoneBased && _milestonePercentageTotal() != 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Milestones must total 100%')),
      );
      return;
    }

    context.read<TaskBloc>().add(
          TaskCreateRequested(
            CreateTaskParams(
              title: _title.text.trim(),
              description: _description.text.trim(),
              category: _category,
              budgetMin: double.tryParse(_budgetMin.text) ?? 0,
              budgetMax: double.tryParse(_budgetMax.text) ?? 0,
              maxRevisions: int.tryParse(_maxRevisions.text) ?? 3,
              milestoneBased: _milestoneBased,
              deadline: DateTime.now()
                  .add(Duration(days: int.tryParse(_deadlineDays.text) ?? 7)),
              milestones: _milestoneBased
                  ? _milestones
                      .asMap()
                      .entries
                      .map((e) => MilestoneDraft(
                            title: e.value.title.text.trim(),
                            description: e.value.title.text.trim(),
                            percentage:
                                int.tryParse(e.value.percentage.text) ?? 0,
                            orderIndex: e.key + 1,
                          ))
                      .toList()
                  : const [],
            ),
          ),
        );
  }
}

final class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(), style: AppTextStyles.eyebrow),
    );
  }
}

final class _MilestoneRow extends StatelessWidget {
  final int index;
  final TextEditingController title;
  final TextEditingController percentage;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _MilestoneRow({
    required this.index,
    required this.title,
    required this.percentage,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.lime,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: title,
              decoration: const InputDecoration(
                hintText: 'Milestone title',
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
          ),
          Container(
            width: 76,
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: TextFormField(
              controller: percentage,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              onChanged: (_) => onChanged(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                hintText: '0',
                suffixText: '%',
                suffixStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.text2,
                ),
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              validator: (v) {
                final p = int.tryParse((v ?? '').trim());
                if (p == null || p < 1 || p > 100) return '!';
                return null;
              },
            ),
          ),
          if (canRemove)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.remove_circle_outline_rounded,
                  size: 20, color: AppColors.text3),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

final class _AddMilestoneButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddMilestoneButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.line,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, size: 18, color: AppColors.text2),
            const SizedBox(width: 7),
            Text(
              'Add milestone',
              style: AppTextStyles.labelLarge
                  .copyWith(fontSize: 13.5, color: AppColors.text2),
            ),
          ],
        ),
      ),
    );
  }
}

final class _BottomBar extends StatelessWidget {
  final Widget child;
  const _BottomBar({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.viewPaddingOf(context).bottom + 16,
      ),
      child: child,
    );
  }
}
