import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../shared/access_denied_view.dart';
import 'student_form_screen.dart';

/// Full student profile detail view with RBAC-gated editing and
/// deactivate/reactivate controls (never permanent deletion).
class StudentDetailScreen extends StatelessWidget {
  const StudentDetailScreen({
    super.key,
    required this.studentId,
  });

  final String studentId;

  Future<void> _toggleActiveStatus(
    BuildContext context, {
    required bool nextActive,
    required String studentName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          nextActive ? 'Reactivate Student?' : 'Deactivate Student?',
        ),
        content: Text(
          nextActive
              ? 'Restore "$studentName" to active status?'
              : '"$studentName" will be marked inactive. Records are preserved and not permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(nextActive ? 'Reactivate' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      AppScope.of(context)
          .setStudentActiveStatus(studentId, isActive: nextActive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final student = controller.studentRepository.findById(user, studentId);

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Profile')),
        body: const AccessDeniedView(moduleName: 'Student Profile'),
      );
    }

    final canManage = AccessPolicy.canManageStudents(user);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile'),
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit student',
              icon: const Icon(Icons.edit_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        StudentFormScreen(existingStudent: student),
                  ),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.1),
                        child: Icon(
                          Icons.person_rounded,
                          size: 30,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              student.fullName,
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${student.id} • ${student.classLabel}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Chip(
                        avatar: Icon(
                          student.isActive
                              ? Icons.check_circle_rounded
                              : Icons.pause_circle_rounded,
                          size: 16,
                          color: student.isActive
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                        label: Text(student.isActive ? 'Active' : 'Inactive'),
                      ),
                      if (student.isDemoData)
                        const Chip(
                          label: Text('DEMO DATA'),
                          backgroundColor: AppColors.warningBg,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.badge_rounded,
                  label: 'Roll Number',
                  value: student.enrollmentNumber,
                ),
                const Divider(),
                _InfoTile(
                  icon: Icons.class_rounded,
                  label: 'Class & Section',
                  value: student.classLabel,
                ),
                const Divider(),
                _InfoTile(
                  icon: Icons.email_rounded,
                  label: 'Email',
                  value: student.email ?? 'Not provided',
                ),
                const Divider(),
                _InfoTile(
                  icon: Icons.phone_rounded,
                  label: 'Contact Phone',
                  value: student.contactPhone ?? 'Not provided',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.family_restroom_rounded,
                  label: 'Parent / Guardian',
                  value: student.guardianName ?? 'Not linked',
                ),
                const Divider(),
                _InfoTile(
                  icon: Icons.group_rounded,
                  label: 'Relationship',
                  value: student.guardianRelationship ?? 'Not specified',
                ),
                const Divider(),
                _InfoTile(
                  icon: Icons.contact_phone_rounded,
                  label: 'Guardian Contact',
                  value: student.guardianContact ?? 'Not provided',
                ),
              ],
            ),
          ),
          if (canManage) ...[
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => _toggleActiveStatus(
                context,
                nextActive: !student.isActive,
                studentName: student.fullName,
              ),
              icon: Icon(
                student.isActive
                    ? Icons.person_off_rounded
                    : Icons.person_rounded,
                color: student.isActive ? AppColors.danger : AppColors.success,
              ),
              label: Text(
                student.isActive
                    ? 'Deactivate Student Record'
                    : 'Reactivate Student Record',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 20),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
      subtitle: Text(
        value,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
