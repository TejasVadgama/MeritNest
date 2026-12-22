import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final results = controller.resultRepository.listVisibleTo(user);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SectionHeader(
          title: 'Academic Results',
          subtitle: 'Subject-wise marks and term summaries',
        ),
        const SizedBox(height: AppSpacing.md),
        if (results.isEmpty)
          const EmptyStateCard(
            icon: Icons.grading_rounded,
            title: 'No Academic Results Yet',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
