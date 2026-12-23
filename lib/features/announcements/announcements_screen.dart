import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/memory/local_demo_data.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/announcement.dart';

/// Interactive Announcements Management screen (FCM-ready).
///
/// - Admin/HOD: create, edit, publish/draft, role/class targeting, archive.
/// - Teacher/Student/Parent: read-only published targeted announcements.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  bool _showArchived = false;

  Future<void> _openForm({Announcement? existing}) async {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    final targetRoles = Set<UserRole>.from(existing?.targetRoles ?? const {});
    final targetClasses = Set<String>.from(existing?.targetClassIds ?? const {});
    var isPublished = existing?.isPublished ?? true;
    var isPinned = existing?.isPinned ?? false;
    String? error;

    final classIds =
        LocalDemoData.standardClasses.map((e) => e.$1).toSet().toList()..sort();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'New Announcement' : 'Edit Announcement',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null) ...[
                  Text(
                    error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Message *'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Target Roles (empty = all roles)',
                  style: Theme.of(ctx).textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: UserRole.values.map((role) {
                    return FilterChip(
                      label: Text(role.label),
                      selected: targetRoles.contains(role),
                      onSelected: (selected) {
                        setDialogState(() {
                          if (selected) {
                            targetRoles.add(role);
                          } else {
                            targetRoles.remove(role);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Target Classes (empty = campus-wide)',
                  style: Theme.of(ctx).textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: classIds.map((classId) {
                    return FilterChip(
                      label: Text(classId),
                      selected: targetClasses.contains(classId),
                      onSelected: (selected) {
                        setDialogState(() {
                          if (selected) {
                            targetClasses.add(classId);
                          } else {
                            targetClasses.remove(classId);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Published'),
                  subtitle: const Text('Drafts stay hidden from non-admins.'),
                  value: isPublished,
                  onChanged: (v) => setDialogState(() => isPublished = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pinned'),
                  value: isPinned,
                  onChanged: (v) => setDialogState(() => isPinned = v),
                ),
              ],
            ),
          ),
          actions: [
            if (existing != null && !existing.isArchived)
              TextButton(
                onPressed: () {
                  controller.archiveAnnouncement(existing.id);
                  Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Archive',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final item = Announcement(
                  id: existing?.id ??
                      'ANN-${DateTime.now().microsecondsSinceEpoch}',
                  title: titleCtrl.text.trim(),
                  body: bodyCtrl.text.trim(),
                  authorUserId: existing?.authorUserId ?? user.id,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                  targetRoles: Set.unmodifiable(targetRoles),
                  targetClassIds: Set.unmodifiable(targetClasses),
                  isPublished: isPublished,
                  isPinned: isPinned,
                  isArchived: existing?.isArchived ?? false,
                  isDemoData: existing?.isDemoData ?? false,
                );
                try {
                  if (existing == null) {
                    controller.publishAnnouncement(item);
                  } else {
                    controller.updateAnnouncement(item);
                  }
                  Navigator.of(ctx).pop();
                } on ValidationException catch (e) {
                  setDialogState(() => error = e.message);
                } on AccessDeniedException catch (e) {
                  setDialogState(() => error = e.message);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final canManage = AccessPolicy.canManageAnnouncements(user);

    final allVisible = controller.announcementRepository.listVisibleTo(
      user,
      userClassIds: controller.classIdsForCurrentUser(),
    );
    final items = allVisible
        .where((a) => _showArchived || !a.isArchived)
        .toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('New Notice'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          96,
        ),
        children: [
          SectionHeader(
            title: 'Announcements',
            subtitle: canManage
                ? 'Create, target, publish & archive campus notices'
                : 'Relevant published notices for your role & class',
          ),
          if (canManage) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilterChip(
                  label: const Text('Show Archived'),
                  selected: _showArchived,
                  onSelected: (v) => setState(() => _showArchived = v),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            const EmptyStateCard(
              icon: Icons.campaign_rounded,
              title: 'No Announcements',
              message: 'No relevant announcements are available right now.',
            )
          else
            ...items.map((notice) {
              final audience = [
                if (notice.targetRoles.isEmpty)
                  'All roles'
                else
                  notice.targetRoles.map((r) => r.label).join(', '),
                if (notice.targetClassIds.isEmpty)
                  'Campus-wide'
                else
                  notice.targetClassIds.join(', '),
              ].join(' • ');

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: canManage ? () => _openForm(existing: notice) : null,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (notice.isPinned) ...[
                                const Icon(
                                  Icons.push_pin_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  notice.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (!notice.isPublished)
                                _Tag('DRAFT', AppColors.warning,
                                    AppColors.warningBg),
                              if (notice.isArchived) ...[
                                const SizedBox(width: 6),
                                _Tag('ARCHIVED', AppColors.unconfigured,
                                    AppColors.unconfiguredBg),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            audience,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            notice.body,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.fg, this.bg);

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
