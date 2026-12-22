import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../domain/models/student_profile.dart';
import '../shared/access_denied_view.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

/// Interactive Student Management directory with search, class/section filters,
/// active status filtering, and Admin/HOD create/edit/deactivate workflows.
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchController = TextEditingController();
  String _selectedClass = 'All';
  String _selectedSection = 'All';
  bool _showInactive = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateForm() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const StudentFormScreen(),
      ),
    );
  }

  Future<void> _openStudentDetail(StudentProfile student) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentDetailScreen(studentId: student.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (!user.isAdmin && !user.isTeacher) {
      return const AccessDeniedView(moduleName: 'Student Directory');
    }

    final canManage = AccessPolicy.canManageStudents(user);
    final allVisible = controller.studentRepository.listVisibleTo(user);

    final classes = <String>{
      'All',
      ...allVisible.map((s) => s.className).where((c) => c.isNotEmpty),
    }.toList()
      ..sort();
    final sections = <String>{
      'All',
      ...allVisible.map((s) => s.section).where((sec) => sec.isNotEmpty),
    }.toList()
      ..sort();

    if (!classes.contains(_selectedClass)) _selectedClass = 'All';
    if (!sections.contains(_selectedSection)) _selectedSection = 'All';

    final query = _searchController.text.trim().toLowerCase();
    final filtered = allVisible.where((s) {
      if (!_showInactive && !s.isActive) return false;
      if (_selectedClass != 'All' && s.className != _selectedClass) {
        return false;
      }
      if (_selectedSection != 'All' && s.section != _selectedSection) {
        return false;
      }
      if (query.isEmpty) return true;
      return s.fullName.toLowerCase().contains(query) ||
          s.enrollmentNumber.toLowerCase().contains(query) ||
          s.id.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: _openCreateForm,
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Student'),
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
            title: 'Student Management',
            subtitle: canManage
                ? '${allVisible.length} record(s) • Admin/HOD full access'
                : '${allVisible.length} record(s) • Authorized classes only',
            trailing: canManage && !controller.isDemoDataLoaded
                ? TextButton.icon(
                    onPressed: () {
                      controller.loadDemoPreviewData();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Loaded synthetic DEMO student records (local only).',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.dataset_outlined, size: 18),
                    label: const Text('Load Demo'),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search by name, roll number, or ID',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 165,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedClass,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: classes
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedClass = value);
                  },
                ),
              ),
              SizedBox(
                width: 125,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSection,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Section',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: sections
                      .map(
                        (sec) => DropdownMenuItem(
                          value: sec,
                          child: Text(sec, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedSection = value);
                    }
                  },
                ),
              ),
              FilterChip(
                label: const Text('Show Inactive'),
                selected: _showInactive,
                onSelected: (value) => setState(() => _showInactive = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (allVisible.isEmpty)
            EmptyStateCard(
              icon: Icons.groups_rounded,
              title: 'No Students Recorded',
              message: canManage
                  ? 'Add a student record directly or load clearly labeled synthetic demo records for local testing.'
                  : 'No students are currently assigned to your authorized classes.',
              actionLabel: canManage ? 'Add Student' : null,
              onAction: canManage ? _openCreateForm : null,
            )
          else if (filtered.isEmpty)
            const EmptyStateCard(
              icon: Icons.search_off_rounded,
              title: 'No Matching Students',
              message: 'Try adjusting your search text or class/section filters.',
            )
          else
            ...filtered.map(
              (student) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _StudentCard(
                  student: student,
                  onTap: () => _openStudentDetail(student),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({
    required this.student,
    required this.onTap,
  });

  final StudentProfile student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = student.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part.isEmpty ? '' : part[0].toUpperCase())
        .join();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: student.isActive
                    ? theme.colorScheme.primary.withValues(alpha: 0.1)
                    : theme.colorScheme.surfaceContainerHighest,
                child: Text(
                  initials.isEmpty ? 'S' : initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: student.isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            student.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (student.isDemoData) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warningBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'DEMO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Roll: ${student.enrollmentNumber} • ${student.classLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: student.isActive
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          student.isActive ? 'Active' : 'Inactive',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: student.isActive
                                ? AppColors.success
                                : AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (student.guardianName != null &&
                            student.guardianName!.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${student.guardianRelationship ?? 'Guardian'}: ${student.guardianName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
