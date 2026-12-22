import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final items = controller.announcementRepository.listVisibleTo(
      user,
      userClassIds: controller.classIdsForCurrentUser(),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SectionHeader(
          title: 'Announcements & Notifications',
          subtitle: 'FCM-ready campus alerts scoped to your role',
        ),
        const SizedBox(height: AppSpacing.md),
        if (items.isEmpty)
          const EmptyStateCard(
            icon: Icons.campaign_rounded,
            title: 'No Announcements',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
