import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/emoji_feedback.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/models/faculty_evaluation.dart';
import 'classification_policy_screen.dart';
import 'evaluation_form_screen.dart';

class EvaluationsScreen extends StatelessWidget {
  const EvaluationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final evaluations = controller.evaluationRepository.listVisibleTo(user);
    final config = controller.evaluationRepository.config;
    final canConfigure = AccessPolicy.canConfigureClassificationPolicy(user);
    final canEvaluate = user.isAdmin || user.isTeacher;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canEvaluate
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EvaluationFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.rate_review_rounded),
              label: const Text('New Evaluation'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          96,
        ),
        children: [
          SectionHeader(
            title: 'Faculty Evaluation & Feedback',
            subtitle: 'Structured evaluation + emoji-based feedback',
            trailing: PolicyStatusBadge(
              isApproved: config.isReadyForClassification,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (canConfigure) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: const Text(
                  'Classification Policy Editor',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  config.isReadyForClassification
                      ? 'v${config.policyVersion} • Approved (${config.criteria.length} criteria)'
                      : 'Unconfigured — configure criteria, scales & thresholds',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ClassificationPolicyScreen(),
                    ),
                  );
                },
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
                    'Emoji Feedback Scale',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: EmojiRating.values
                        .map(
                          (rating) =>
                              EmojiFeedbackBadge(rating: rating, compact: true),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Authorized Evaluations (${evaluations.length})',
            subtitle: canEvaluate
                ? 'Drafts remain hidden from students and parents'
                : 'Released evaluations only',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (evaluations.isEmpty)
            const EmptyStateCard(
              icon: Icons.emoji_emotions_rounded,
              title: 'No Evaluations Recorded',
              message:
                  'Incomplete evaluations remain marked Incomplete and will never '
                  'automatically receive Bronze.',
            )
          else
            ...evaluations.map(
              (ev) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _EvaluationCard(
                  evaluation: ev,
                  canEdit: canEvaluate,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EvaluationCard extends StatelessWidget {
  const _EvaluationCard({
    required this.evaluation,
    required this.canEdit,
  });

  final FacultyEvaluation evaluation;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final student =
        controller.studentRepository.findById(user, evaluation.studentId);
    final theme = Theme.of(context);

    final statusColor = switch (evaluation.status) {
      EvaluationStatus.completed => AppColors.success,
      EvaluationStatus.incomplete => AppColors.incomplete,
      EvaluationStatus.draft => AppColors.warning,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canEdit
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        EvaluationFormScreen(existingEvaluation: evaluation),
                  ),
                );
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      student?.fullName ?? evaluation.studentId,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (evaluation.isDemoData) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'DEMO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    evaluation.status.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${evaluation.term}'
                '${evaluation.appliedPolicyVersion != null ? ' • Policy v${evaluation.appliedPolicyVersion}' : ''}'
                '${evaluation.recordedWeightedScore != null ? ' • ${evaluation.recordedWeightedScore!.toStringAsFixed(1)}%' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (evaluation.recordedTier != null)
                    TierBadge(tier: evaluation.recordedTier!),
                  if (evaluation.emojiFeedback != null)
                    EmojiFeedbackBadge(
                      rating: evaluation.emojiFeedback!,
                      compact: true,
                    ),
                ],
              ),
              if (evaluation.comments.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  evaluation.comments,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
