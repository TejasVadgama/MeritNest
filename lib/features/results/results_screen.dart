import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/models/academic_result.dart';

/// Interactive Academic Results Management screen.
///
/// - Admin/HOD & Teacher: filter by class/student/subject/term, add & update
///   marks with strict validation (no invented grading scales or pass marks).
/// - Student & Parent: read-only personal / linked child results history.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  String _selectedClass = 'All';
  String _selectedStudent = 'All';
  String _selectedSubject = 'All';
  String _selectedTerm = 'All';

  Future<void> _openResultForm({AcademicResult? existing}) async {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final students = controller.studentRepository
        .listVisibleTo(user, includeInactive: false);

    if (students.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active authorized students available.'),
        ),
      );
      return;
    }

    String? studentId = existing?.studentId ?? students.first.id;
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final termCtrl = TextEditingController(text: existing?.term ?? '');
    final marksCtrl = TextEditingController(
      text: existing != null
          ? existing.marksObtained.toStringAsFixed(
              existing.marksObtained % 1 == 0 ? 0 : 1,
            )
          : '',
    );
    final maxCtrl = TextEditingController(
      text: existing != null
          ? existing.maxMarks.toStringAsFixed(
              existing.maxMarks % 1 == 0 ? 0 : 1,
            )
          : '100',
    );
    final remarksCtrl = TextEditingController(text: existing?.remarks ?? '');
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Academic Result' : 'Edit Result'),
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
                if (existing == null)
                  DropdownButtonFormField<String>(
                    initialValue: studentId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Student *'),
                    items: students
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              '${s.fullName} (${s.classLabel})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setDialogState(() => studentId = v),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(labelText: 'Subject *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: termCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Assessment / Term *',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: marksCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Marks *',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: maxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Max Marks *',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: remarksCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final marks = double.tryParse(marksCtrl.text.trim());
                final maxMarks = double.tryParse(maxCtrl.text.trim());
                if (marks == null || maxMarks == null) {
                  setDialogState(
                    () => error = 'Enter valid numeric marks and maximum marks.',
                  );
                  return;
                }
                final selectedStudent = existing == null
                    ? controller.studentRepository.findById(user, studentId!)
                    : null;
                final classId = existing?.classId ?? selectedStudent?.classId;
                if (classId == null) {
                  setDialogState(() => error = 'Student not authorized.');
                  return;
                }
                final result = AcademicResult(
                  id: existing?.id ??
                      'RES-${DateTime.now().microsecondsSinceEpoch}',
                  studentId: existing?.studentId ?? studentId!,
                  classId: classId,
                  term: termCtrl.text.trim(),
                  subject: subjectCtrl.text.trim(),
                  marksObtained: marks,
                  maxMarks: maxMarks,
                  recordedByUserId: existing?.recordedByUserId ?? user.id,
                  recordedAt: existing?.recordedAt ?? DateTime.now(),
                  remarks: remarksCtrl.text.trim(),
                  isDemoData: existing?.isDemoData ?? false,
                );
                try {
                  if (existing == null) {
                    controller.addResult(result);
                  } else {
                    controller.updateResult(result);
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

    subjectCtrl.dispose();
    termCtrl.dispose();
    marksCtrl.dispose();
    maxCtrl.dispose();
    remarksCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final canManage = user.isAdmin || user.isTeacher;

    final allResults = controller.resultRepository.listVisibleTo(user);
    final classes = <String>{'All', ...allResults.map((r) => r.classId)}
        .toList()
      ..sort();
    final students = <String>{'All', ...allResults.map((r) => r.studentId)}
        .toList()
      ..sort();
    final subjects = <String>{'All', ...allResults.map((r) => r.subject)}
        .toList()
      ..sort();
    final terms = <String>{'All', ...allResults.map((r) => r.term)}.toList()
      ..sort();

    if (!classes.contains(_selectedClass)) _selectedClass = 'All';
    if (!students.contains(_selectedStudent)) _selectedStudent = 'All';
    if (!subjects.contains(_selectedSubject)) _selectedSubject = 'All';
    if (!terms.contains(_selectedTerm)) _selectedTerm = 'All';

    final filtered = allResults.where((r) {
      if (_selectedClass != 'All' && r.classId != _selectedClass) return false;
      if (_selectedStudent != 'All' && r.studentId != _selectedStudent) {
        return false;
      }
      if (_selectedSubject != 'All' && r.subject != _selectedSubject) {
        return false;
      }
      if (_selectedTerm != 'All' && r.term != _selectedTerm) return false;
      return true;
    }).toList();

    final percentages = filtered
        .map((r) => r.percentage)
        .whereType<double>()
        .toList();
    final avgPct = percentages.isEmpty
        ? null
        : percentages.reduce((a, b) => a + b) / percentages.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openResultForm(),
              icon: const Icon(Icons.add_chart_rounded),
              label: const Text('Add Result'),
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
            title: 'Academic Results',
            subtitle: canManage
                ? 'Manage marks & review authorized summaries'
                : 'Read-only personal academic results',
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (canManage)
                _FilterDropdown(
                  label: 'Class',
                  value: _selectedClass,
                  items: classes,
                  onChanged: (v) => setState(() => _selectedClass = v),
                ),
              if (canManage)
                _FilterDropdown(
                  label: 'Student',
                  value: _selectedStudent,
                  items: students,
                  onChanged: (v) => setState(() => _selectedStudent = v),
                ),
              _FilterDropdown(
                label: 'Subject',
                value: _selectedSubject,
                items: subjects,
                onChanged: (v) => setState(() => _selectedSubject = v),
              ),
              _FilterDropdown(
                label: 'Term',
                value: _selectedTerm,
                items: terms,
                onChanged: (v) => setState(() => _selectedTerm = v),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _SummaryMetric('Entries', '${filtered.length}'),
                  _SummaryMetric(
                    'Average Score',
                    avgPct == null ? 'N/A' : '${avgPct.toStringAsFixed(1)}%',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (filtered.isEmpty)
            const EmptyStateCard(
              icon: Icons.grading_rounded,
              title: 'No Academic Results Found',
              message: 'No results match the current filter.',
            )
          else
            ...filtered.map((result) {
              final student = controller.studentRepository
                  .findById(user, result.studentId);
              final pct = result.percentage;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: canManage
                        ? () => _openResultForm(existing: result)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${result.subject} • ${student?.fullName ?? result.studentId}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${result.term} • ${result.classId}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                                if (result.remarks.isNotEmpty)
                                  Text(
                                    result.remarks,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${result.marksObtained.toStringAsFixed(result.marksObtained % 1 == 0 ? 0 : 1)} / '
                                '${result.maxMarks.toStringAsFixed(result.maxMarks % 1 == 0 ? 0 : 1)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (pct != null)
                                Text(
                                  '${pct.toStringAsFixed(1)}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.secondary),
                                ),
                            ],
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

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 145,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        items: items
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(item, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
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
