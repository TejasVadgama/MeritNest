import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/emoji_feedback.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/models/faculty_evaluation.dart';

/// Longitudinal Performance History grouped by assessment period.
///
/// Displays category-wise scores, recorded policy version snapshots, emoji
/// indicators with text labels, faculty feedback, and explicit incomplete or
/// unconfigured status without inventing missing results.
class PerformanceHistoryScreen extends StatelessWidget {
  const PerformanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final evaluations = controller.evaluationRepository
        .listVisibleTo(user)
        .where((e) => user.isAdmin || user.isTeacher ? true : e.isReleased)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final grouped = <String, List<FacultyEvaluation>>{};
    for (final ev in evaluations) {
      grouped.putIfAbsent(ev.term, () => []).add(ev);
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionHeader(
          title: 'Performance History',
          subtitle: user.isStudent || user.isParent
              ? 'Released evaluations by assessment period'
              : 'Authorized student evaluation history by period',
        ),
        const SizedBox(height: AppSpacing.md),
        if (grouped.isEmpty)
          const EmptyStateCard(
            icon: Icons.timeline_rounded,
            title: 'No Performance History Yet',
            message:
                'Released faculty evaluations will appear here grouped by assessment period.',
          )
        else
          for (final entry in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: AppSpacing.sm,
              ),
              child: Text(
                entry.key,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ),
            ...entry.value.map(
              (ev) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _HistoryCard(evaluation: ev),
              ),
            ),
          ],
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.evaluation});

  final FacultyEvaluation evaluation;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final student =
        controller.studentRepository.findById(user, evaluation.studentId);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student?.fullName ?? evaluation.studentId,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${evaluation.status.label}'
                        '${evaluation.appliedPolicyVersion != null ? ' • Policy v${evaluation.appliedPolicyVersion}' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (evaluation.isDemoData)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                TierBadge(
                  tier: evaluation.recordedTier ??
                      (evaluation.status == EvaluationStatus.completed
                          ? PerformanceTier.unconfigured
                          : PerformanceTier.incomplete),
                ),
                if (evaluation.emojiFeedback != null)
                  EmojiFeedbackBadge(rating: evaluation.emojiFeedback!),
                if (evaluation.recordedWeightedScore != null)
                  Chip(
                    label: Text(
                      'Overall: ${evaluation.recordedWeightedScore!.toStringAsFixed(1)}%',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (evaluation.criteriaScores.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Category Breakdown',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              ...evaluation.criteriaScores.entries.map((entry) {
                final label = evaluation.criteriaLabels[entry.key] ?? entry.key;
                final pct = entry.value.clamp(0.0, 100.0);
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            '${pct.toStringAsFixed(1)}%',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: pct / 100.0,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
                );
              }),
            ],
            if (evaluation.comments.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Faculty Feedback',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(
                evaluation.comments,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
