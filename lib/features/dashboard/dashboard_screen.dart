import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/backend_status_banner.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/enums/user_role.dart';

/// Role-tailored overview dashboard backed by live repository queries.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToModule,
  });

  final ValueChanged<String> onNavigateToModule;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final theme = Theme.of(context);

    final userClassIds = controller.classIdsForCurrentUser();
    final studentsCount = controller.studentRepository.listVisibleTo(user).length;
    final attendanceCount =
        controller.attendanceRepository.listVisibleTo(user).length;
    final homeworkCount = controller.homeworkRepository
        .listItemsVisibleTo(user, userClassIds: userClassIds)
        .length;
    final evaluationsCount =
        controller.evaluationRepository.listVisibleTo(user).length;
    final resultsCount = controller.resultRepository.listVisibleTo(user).length;
    final feesCount = controller.feeRepository.listVisibleTo(user).length;
    final announcementsCount = controller.announcementRepository
        .listVisibleTo(user, userClassIds: userClassIds)
        .length;
    final config = controller.evaluationRepository.config;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const BackendStatusBanner(compact: true),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.person_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${user.role.label} • ${user.role.description}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeader(
          title: 'Workspace Overview',
          subtitle: 'Live counts scoped by your active role permissions',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 700 ? 4 : 2;
            final metrics = <Widget>[
              if (user.isAdmin || user.isTeacher)
                MetricCard(
                  label: 'Authorized Students',
                  value: '$studentsCount',
                  icon: Icons.groups_rounded,
                  subtitle: user.isAdmin ? 'Institution-wide' : 'Assigned only',
                  onTap: () => onNavigateToModule('students'),
                ),
              MetricCard(
                label: 'Attendance Records',
                value: '$attendanceCount',
                icon: Icons.fact_check_rounded,
                accentColor: AppColors.secondary,
                onTap: () => onNavigateToModule('attendance'),
              ),
              MetricCard(
                label: 'Homework Items',
                value: '$homeworkCount',
                icon: Icons.assignment_rounded,
                accentColor: AppColors.info,
                onTap: () => onNavigateToModule('homework'),
              ),
              MetricCard(
                label: 'Evaluations',
                value: '$evaluationsCount',
                icon: Icons.emoji_emotions_rounded,
                accentColor: AppColors.achievement,
                onTap: () => onNavigateToModule('evaluations'),
              ),
              MetricCard(
                label: 'Academic Results',
                value: '$resultsCount',
                icon: Icons.grading_rounded,
                onTap: () => onNavigateToModule('results'),
              ),
              if (!user.isTeacher)
                MetricCard(
                  label: 'Fee Records',
                  value: '$feesCount',
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: AppColors.success,
                  onTap: () => onNavigateToModule('fees'),
                ),
              MetricCard(
                label: 'Announcements',
                value: '$announcementsCount',
                icon: Icons.campaign_rounded,
                accentColor: AppColors.incomplete,
                onTap: () => onNavigateToModule('announcements'),
              ),
            ];

            return GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: columns == 4 ? 1.3 : 1.12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: metrics,
            );
          },
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'Classification Policy Status',
          subtitle: 'Bronze / Silver / Gold rules require explicit approval',
          trailing: PolicyStatusBadge(
            isApproved: config.isReadyForClassification,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  config.isReadyForClassification
                      ? 'Approved institutional thresholds are active.'
                      : 'Institutional thresholds are not yet configured or approved.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Policy safeguard: Incomplete evaluations are always marked '
                  '"Incomplete" and never automatically receive Bronze.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    TierBadge(tier: PerformanceTier.incomplete),
                    TierBadge(tier: PerformanceTier.unconfigured),
                    TierBadge(tier: PerformanceTier.bronze),
                    TierBadge(tier: PerformanceTier.silver),
                    TierBadge(tier: PerformanceTier.gold),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (user.role == UserRole.student || user.role == UserRole.parent)
          const EmptyStateCard(
            icon: Icons.timeline_rounded,
            title: 'No Performance History Yet',
            message:
                'Once faculty evaluations and academic results are recorded for '
                'your authorized profile, they will appear in the timeline.',
          )
        else
          EmptyStateCard(
            icon: Icons.rocket_launch_rounded,
            title: 'Ready for Stage 2 Data Entry',
            message:
                'Your architecture, RBAC policy engine, and classification '
                'safeguards are active. Connect Firebase later without changing '
                'any feature UI code.',
            actionLabel: 'Review Settings',
            onAction: () => onNavigateToModule('settings'),
          ),
      ],
    );
  }
}
