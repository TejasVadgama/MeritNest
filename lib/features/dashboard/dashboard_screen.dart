import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/backend_status_banner.dart';
import '../../core/widgets/emoji_feedback.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/enums/user_role.dart';

/// Role-tailored institutional dashboard powered exclusively by authorized
/// live repository records.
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
    final students = controller.studentRepository.listVisibleTo(user);
    final activeClasses = students.map((s) => s.classId).toSet().length;
    final attendance = controller.attendanceRepository.listVisibleTo(user);
    final homework = controller.homeworkRepository
        .listItemsVisibleTo(user, userClassIds: userClassIds);
    final evaluations = controller.evaluationRepository.listVisibleTo(user);
    final results = controller.resultRepository.listVisibleTo(user);
    final fees = controller.feeRepository.listVisibleTo(user);
    final announcements = controller.announcementRepository
        .listVisibleTo(user, userClassIds: userClassIds)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final config = controller.evaluationRepository.config;

    final presentCount =
        attendance.where((a) => a.status == AttendanceStatus.present).length;
    final pendingFeeBalance =
        fees.fold<double>(0, (sum, f) => sum + f.balance);

    final completedCount = evaluations
        .where((e) => e.status == EvaluationStatus.completed)
        .length;
    final incompleteCount = evaluations
        .where((e) => e.status == EvaluationStatus.incomplete)
        .length;
    final draftCount =
        evaluations.where((e) => e.status == EvaluationStatus.draft).length;

    final releasedEvaluations = evaluations
        .where((e) => e.isReleased)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const BackendStatusBanner(compact: true),
        const SizedBox(height: AppSpacing.md),
        // Institutional Identity Header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    switch (user.role) {
                      UserRole.adminHod => Icons.admin_panel_settings_rounded,
                      UserRole.teacherFaculty => Icons.co_present_rounded,
                      UserRole.student => Icons.school_rounded,
                      UserRole.parent => Icons.family_restroom_rounded,
                    },
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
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
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(
          title: switch (user.role) {
            UserRole.adminHod => 'Institutional Overview',
            UserRole.teacherFaculty => 'Assigned Academic Scope',
            UserRole.student => 'My Academic Overview',
            UserRole.parent => 'Linked Student Overview',
          },
          subtitle: 'Live metrics scoped by your authorized role',
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 700 ? 4 : 2;
            final metrics = <Widget>[
              if (user.isAdmin || user.isTeacher)
                MetricCard(
                  label: 'Authorized Students',
                  value: '${students.length}',
                  icon: Icons.groups_rounded,
                  subtitle: user.isAdmin
                      ? '$activeClasses active classes'
                      : '${user.authorizedClassIds.length} assigned classes',
                  onTap: () => onNavigateToModule('students'),
                ),
              MetricCard(
                label: 'Attendance Records',
                value: '${attendance.length}',
                icon: Icons.fact_check_rounded,
                accentColor: AppColors.secondary,
                subtitle: attendance.isEmpty
                    ? 'No entries yet'
                    : '$presentCount present',
                onTap: () => onNavigateToModule('attendance'),
              ),
              MetricCard(
                label: 'Homework Items',
                value: '${homework.length}',
                icon: Icons.assignment_rounded,
                accentColor: AppColors.info,
                onTap: () => onNavigateToModule('homework'),
              ),
              MetricCard(
                label: 'Evaluations',
                value: '${evaluations.length}',
                icon: Icons.emoji_emotions_rounded,
                accentColor: AppColors.achievement,
                onTap: () => onNavigateToModule(
                  user.isStudent || user.isParent ? 'history' : 'evaluations',
                ),
              ),
              MetricCard(
                label: 'Academic Results',
                value: '${results.length}',
                icon: Icons.grading_rounded,
                onTap: () => onNavigateToModule('results'),
              ),
              if (!user.isTeacher)
                MetricCard(
                  label: 'Fee Records',
                  value: '${fees.length}',
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: AppColors.success,
                  subtitle: fees.isEmpty
                      ? 'No records'
                      : 'Balance: ${pendingFeeBalance.toStringAsFixed(0)}',
                  onTap: () => onNavigateToModule('fees'),
                ),
              MetricCard(
                label: 'Announcements',
                value: '${announcements.length}',
                icon: Icons.campaign_rounded,
                accentColor: AppColors.incomplete,
                onTap: () => onNavigateToModule('announcements'),
              ),
            ];

            return GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: columns == 4 ? 1.3 : 1.08,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: metrics,
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        if (user.isAdmin || user.isTeacher) ...[
          SectionHeader(
            title: 'Evaluation Completion Summary',
            subtitle: user.isAdmin
                ? 'Authorized institution-wide status'
                : 'Assigned class evaluation status',
            trailing: TextButton(
              onPressed: () => onNavigateToModule('evaluations'),
              child: const Text('Manage'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _SummaryStat('Completed', completedCount, AppColors.success),
                  _SummaryStat(
                    'Incomplete',
                    incompleteCount,
                    AppColors.incomplete,
                  ),
                  _SummaryStat('Drafts', draftCount, AppColors.warning),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: 'Classification Policy Status',
            subtitle: 'Bronze / Silver / Gold rules require explicit approval',
            trailing: PolicyStatusBadge(
              isApproved: config.isReadyForClassification,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    config.isReadyForClassification
                        ? 'Approved policy v${config.policyVersion} is active.'
                        : 'Thresholds are unconfigured until approved by Principal / HOD.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Incomplete evaluations are always labeled "Incomplete" and never automatically receive Bronze.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else ...[
          if (releasedEvaluations.isEmpty)
            const EmptyStateCard(
              icon: Icons.timeline_rounded,
              title: 'No Released Evaluations Yet',
              message:
                  'Released faculty evaluations and emoji feedback will appear here once published.',
            )
          else ...[
            SectionHeader(
              title: 'Latest Released Evaluation',
              subtitle: releasedEvaluations.first.term,
              trailing: TextButton(
                onPressed: () => onNavigateToModule('history'),
                child: const Text('View History'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        if (releasedEvaluations.first.recordedTier != null)
                          TierBadge(
                            tier: releasedEvaluations.first.recordedTier!,
                          ),
                        if (releasedEvaluations.first.emojiFeedback != null)
                          EmojiFeedbackBadge(
                            rating: releasedEvaluations.first.emojiFeedback!,
                          ),
                      ],
                    ),
                    if (releasedEvaluations.first.comments.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(releasedEvaluations.first.comments),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
        if (announcements.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: 'Latest Announcement',
            trailing: TextButton(
              onPressed: () => onNavigateToModule('announcements'),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.campaign_rounded,
                color: AppColors.primary,
              ),
              title: Text(
                announcements.first.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                announcements.first.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
