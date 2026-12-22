import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final records = controller.attendanceRepository.listVisibleTo(user);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionHeader(
          title: 'Attendance',
          subtitle: user.isAdmin || user.isTeacher
              ? 'Mark and review attendance for authorized students'
              : 'Personal attendance summary',
        ),
        const SizedBox(height: AppSpacing.md),
        if (records.isEmpty)
          const EmptyStateCard(
            icon: Icons.fact_check_rounded,
            title: 'No Attendance Entries',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
