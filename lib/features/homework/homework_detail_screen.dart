import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/models/homework_item.dart';
import 'homework_form_screen.dart';

/// Homework detail view supporting:
/// - Teacher/Admin: edit homework & review/give feedback on submissions.
/// - Student: submit local text-based work & inspect status/feedback.
/// - Parent: read-only linked child submission status & feedback.
class HomeworkDetailScreen extends StatefulWidget {
  const HomeworkDetailScreen({
    super.key,
    required this.item,
  });

  final HomeworkItem item;

  @override
  State<HomeworkDetailScreen> createState() => _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends State<HomeworkDetailScreen> {
  final _submissionController = TextEditingController();
  String? _errorBanner;
  bool _prefilled = false;

  @override
  void dispose() {
    _submissionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  void _submitWork(HomeworkItem item) {
    setState(() => _errorBanner = null);
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final studentId = user.selfStudentId;
    if (studentId == null) {
      setState(() => _errorBanner = 'No student profile linked.');
      return;
    }
    try {
      controller.submitHomework(
        classId: item.classId,
        submission: HomeworkSubmission(
          id: 'SUB-${item.id}-$studentId',
          homeworkId: item.id,
          studentId: studentId,
          status: HomeworkStatus.submitted,
          submissionText: _submissionController.text.trim(),
          submittedAt: DateTime.now(),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Local text submission saved successfully.'),
          ),
        );
      }
    } on ValidationException catch (e) {
      setState(() => _errorBanner = e.message);
    } on AccessDeniedException catch (e) {
      setState(() => _errorBanner = e.message);
    }
  }

  Future<void> _reviewSubmission(
    HomeworkItem item,
    HomeworkSubmission submission,
  ) async {
    final feedbackCtrl = TextEditingController(text: submission.feedback);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Review Submission'),
        content: TextField(
          controller: feedbackCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Feedback for student',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Mark Reviewed'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      try {
        AppScope.of(context).reviewHomeworkSubmission(
          submissionId: submission.id,
          classId: item.classId,
          feedback: feedbackCtrl.text,
        );
      } on AccessDeniedException catch (e) {
        setState(() => _errorBanner = e.message);
      }
    }
    feedbackCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final latestList = controller.homeworkRepository.listItemsVisibleTo(
      user,
      userClassIds: controller.classIdsForCurrentUser(),
    );
    final current = latestList.firstWhere(
      (i) => i.id == widget.item.id,
      orElse: () => widget.item,
    );

    final canManage =
        AccessPolicy.canManageHomework(user, classId: current.classId);
    final submissions = controller.homeworkRepository
        .listSubmissionsFor(user, current.id);

    if (user.isStudent && !_prefilled && submissions.isNotEmpty) {
      _submissionController.text = submissions.first.submissionText;
      _prefilled = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Homework Details'),
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit homework',
              icon: const Icon(Icons.edit_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HomeworkFormScreen(existingItem: current),
                  ),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (_errorBanner != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _errorBanner!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${current.subject} • ${current.classId} • Due ${_formatDate(current.dueDate)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(current.description),
                  if (current.instructions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Instructions',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(current.instructions),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (user.isStudent) ...[
            Card(
              color: AppColors.warningBg,
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Local text submission only — file/cloud uploads are disabled until Firebase Storage is configured.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.warning,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      submissions.isEmpty
                          ? 'Submit Your Work'
                          : 'Your Submission (${submissions.first.status.label})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _submissionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Write your homework response here...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: () => _submitWork(current),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        submissions.isEmpty
                            ? 'Submit Homework'
                            : 'Update Submission',
                      ),
                    ),
                    if (submissions.isNotEmpty &&
                        submissions.first.feedback.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Teacher Feedback',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(submissions.first.feedback),
                    ],
                  ],
                ),
              ),
            ),
          ] else ...[
            SectionHeader(
              title: 'Submissions (${submissions.length})',
              subtitle: canManage
                  ? 'Tap a submission to review and add feedback'
                  : 'Linked student submission status',
            ),
            const SizedBox(height: AppSpacing.sm),
            if (submissions.isEmpty)
              const EmptyStateCard(
                icon: Icons.inbox_rounded,
                title: 'No Submissions Yet',
                message: 'Submitted student work will appear here.',
              )
            else
              ...submissions.map((sub) {
                final student = controller.studentRepository
                    .findById(user, sub.studentId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: canManage
                          ? () => _reviewSubmission(current, sub)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  student?.fullName ?? sub.studentId,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  sub.status.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: sub.status ==
                                                HomeworkStatus.reviewed
                                            ? AppColors.success
                                            : AppColors.secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(sub.submissionText),
                            if (sub.feedback.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Feedback: ${sub.feedback}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}
