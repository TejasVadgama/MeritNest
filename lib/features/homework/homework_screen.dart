import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class HomeworkScreen extends StatelessWidget {
  const HomeworkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final items = controller.homeworkRepository.listItemsVisibleTo(
      user,
      userClassIds: controller.classIdsForCurrentUser(),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionHeader(
          title: 'Homework',
          subtitle: user.isAdmin || user.isTeacher
              ? 'Assign and review coursework'
              : 'View assigned homework and submission status',
        ),
        const SizedBox(height: AppSpacing.md),
        if (items.isEmpty)
          const EmptyStateCard(
            icon: Icons.assignment_rounded,
            title: 'No Homework Assigned',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
