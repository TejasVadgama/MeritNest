import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../domain/enums/evaluation_enums.dart';
import 'classification_policy_screen.dart';

class EvaluationsScreen extends StatelessWidget {
  const EvaluationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final evaluations = controller.evaluationRepository.listVisibleTo(user);
    final config = controller.evaluationRepository.config;
    final canConfigure = AccessPolicy.canConfigureClassificationPolicy(user);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                        (rating) => Chip(
                          label: Text('${rating.emoji} ${rating.label}'),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (evaluations.isEmpty)
          const EmptyStateCard(
            icon: Icons.emoji_emotions_rounded,
            title: 'No Evaluations Recorded',
            message:
                'Incomplete evaluations remain marked Incomplete and will never '
                'automatically receive Bronze. Full evaluation entry arrives in Phase 2B.',
          ),
      ],
    );
  }
}
