import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class PerformanceHistoryScreen extends StatelessWidget {
  const PerformanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final evaluations = controller.evaluationRepository.listVisibleTo(user);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SectionHeader(
          title: 'Performance History',
          subtitle: 'Longitudinal view of evaluations, attendance & results',
        ),
        const SizedBox(height: AppSpacing.md),
        if (evaluations.isEmpty)
          const EmptyStateCard(
            icon: Icons.timeline_rounded,
            title: 'No History Recorded',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
