import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/models/attendance_record.dart';

/// Interactive Attendance Management screen scoped by active role permissions.
///
/// - Admin/HOD & Teacher: mark class attendance, edit authorized records,
///   filter by class and date, review summary counts.
/// - Student & Parent: read-only own / linked child attendance history.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String _selectedClassId = 'All';
  DateTime? _selectedDate;

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _openMarkAttendance() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MarkAttendanceScreen(),
      ),
    );
  }

  Future<void> _editRecord(AttendanceRecord record) async {
    final subjectCtrl = TextEditingController(text: record.subject);
    final remarksCtrl = TextEditingController(text: record.remarks);
    var status = record.status;
    String? error;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Attendance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${record.dateKey} • ${record.classId}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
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
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: AttendanceStatus.values.map((s) {
                    return ChoiceChip(
                      label: Text(s.label),
                      selected: status == s,
                      onSelected: (_) => setDialogState(() => status = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject (optional)',
                  ),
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
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  AppScope.of(context).updateAttendance(
                    record.copyWith(
                      status: status,
                      subject: subjectCtrl.text.trim(),
                      remarks: remarksCtrl.text.trim(),
                    ),
                  );
                  Navigator.of(ctx).pop(true);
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
    remarksCtrl.dispose();

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance record updated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final canManage = user.isAdmin || user.isTeacher;

    final allRecords = controller.attendanceRepository.listVisibleTo(user);
    final classIds = <String>{
      'All',
      ...allRecords.map((r) => r.classId),
      if (user.isTeacher) ...user.authorizedClassIds,
    }.toList()
      ..sort();

    if (!classIds.contains(_selectedClassId)) _selectedClassId = 'All';

    final filtered = allRecords.where((r) {
      if (_selectedClassId != 'All' && r.classId != _selectedClassId) {
        return false;
      }
      if (_selectedDate != null && r.dateKey != _formatDate(_selectedDate!)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final presentCount =
        filtered.where((r) => r.status == AttendanceStatus.present).length;
    final absentCount =
        filtered.where((r) => r.status == AttendanceStatus.absent).length;
    final lateCount =
        filtered.where((r) => r.status == AttendanceStatus.late).length;
    final excusedCount =
        filtered.where((r) => r.status == AttendanceStatus.excused).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: _openMarkAttendance,
              icon: const Icon(Icons.fact_check_rounded),
              label: const Text('Mark Attendance'),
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
            title: 'Attendance Management',
            subtitle: canManage
                ? 'Mark and update authorized class attendance'
                : 'Read-only attendance summary',
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (canManage)
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedClassId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Class',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: classIds
                        .map(
                          (id) => DropdownMenuItem(
                            value: id,
                            child: Text(id, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedClassId = value);
                      }
                    },
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(
                  _selectedDate == null
                      ? 'All Dates'
                      : _formatDate(_selectedDate!),
                ),
                onPressed: _pickDate,
              ),
              if (_selectedDate != null)
                TextButton(
                  onPressed: () => setState(() => _selectedDate = null),
                  child: const Text('Clear Date'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _CountStat('Present', presentCount, AppColors.success),
                  _CountStat('Absent', absentCount, AppColors.danger),
                  _CountStat('Late', lateCount, AppColors.warning),
                  _CountStat('Excused', excusedCount, AppColors.info),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.fact_check_rounded,
              title: 'No Attendance Entries',
              message: canManage
                  ? 'No records match your filters. Tap "Mark Attendance" to record attendance for an authorized class.'
                  : 'No attendance records have been posted for the selected filter yet.',
            )
          else
            ...filtered.map((record) {
              final student = controller.studentRepository
                  .findById(user, record.studentId);
              final statusColor = switch (record.status) {
                AttendanceStatus.present => AppColors.success,
                AttendanceStatus.absent => AppColors.danger,
                AttendanceStatus.late => AppColors.warning,
                AttendanceStatus.excused => AppColors.info,
              };

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: canManage ? () => _editRecord(record) : null,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 44,
                            decoration: BoxDecoration(
                              color: statusColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  student?.fullName ?? record.studentId,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${record.dateKey} • ${record.classId}'
                                  '${record.subject.isNotEmpty ? ' • ${record.subject}' : ''}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                                if (record.remarks.isNotEmpty)
                                  Text(
                                    record.remarks,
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
                                record.status.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              if (record.isDemoData)
                                const Text(
                                  'DEMO',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning,
                                  ),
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

/// Full-screen batch attendance marking workflow for an authorized class & date.
class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key});

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final _subjectController = TextEditingController();
  DateTime _date = DateTime.now();
  String? _selectedClassId;
  final Map<String, AttendanceStatus> _statuses = {};
  String? _errorBanner;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final activeStudents = controller.studentRepository
        .listVisibleTo(user, includeInactive: false);
    final classes = activeStudents.map((s) => s.classId).toSet().toList()
      ..sort();
    _selectedClassId = classes.isNotEmpty ? classes.first : null;
    for (final s in activeStudents) {
      _statuses[s.id] = AttendanceStatus.present;
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _subjectController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _saveAll() {
    setState(() => _errorBanner = null);
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final classId = _selectedClassId;
    if (classId == null) {
      setState(() => _errorBanner = 'No authorized class available.');
      return;
    }

    final students = controller.studentRepository
        .listVisibleTo(user, includeInactive: false)
        .where((s) => s.classId == classId)
        .toList();

    var savedCount = 0;
    var skippedDuplicates = 0;
    final subject = _subjectController.text.trim();

    try {
      for (final student in students) {
        final entry = AttendanceRecord(
          id: 'ATT-${DateTime.now().microsecondsSinceEpoch}-${student.id}',
          studentId: student.id,
          classId: student.classId,
          date: _date,
          status: _statuses[student.id] ?? AttendanceStatus.present,
          markedByUserId: user.id,
          subject: subject,
        );
        try {
          controller.recordAttendance(entry);
          savedCount++;
        } on ValidationException {
          skippedDuplicates++;
        }
      }
    } on AccessDeniedException catch (e) {
      setState(() => _errorBanner = e.message);
      return;
    }

    if (!mounted) return;
    if (savedCount == 0 && skippedDuplicates > 0) {
      setState(
        () => _errorBanner =
            'Attendance already exists for all students in $classId on ${_formatDate(_date)}. Edit existing entries from the list instead.',
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          skippedDuplicates > 0
              ? 'Saved $savedCount record(s); skipped $skippedDuplicates duplicate(s).'
              : 'Saved attendance for $savedCount student(s).',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final activeStudents = controller.studentRepository
        .listVisibleTo(user, includeInactive: false);
    final classes = activeStudents.map((s) => s.classId).toSet().toList()
      ..sort();
    final classStudents = activeStudents
        .where((s) => s.classId == _selectedClassId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mark Attendance')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (_errorBanner != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _errorBanner!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (classes.isEmpty)
            const EmptyStateCard(
              icon: Icons.groups_rounded,
              title: 'No Active Authorized Students',
              message: 'Assign active students to your authorized classes first.',
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedClassId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Class *'),
                      items: classes
                          .map(
                            (id) => DropdownMenuItem(
                              value: id,
                              child: Text(id),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedClassId = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Subject / Session (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_rounded),
                      title: Text('Date: ${_formatDate(_date)}'),
                      trailing: TextButton(
                        onPressed: _pickDate,
                        child: const Text('Change'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ...classStudents.map((student) {
              final current = _statuses[student.id] ?? AttendanceStatus.present;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Roll: ${student.enrollmentNumber}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: AttendanceStatus.values.map((s) {
                            return ChoiceChip(
                              label: Text(s.label),
                              selected: current == s,
                              onSelected: (_) =>
                                  setState(() => _statuses[student.id] = s),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _saveAll,
              icon: const Icon(Icons.save_rounded),
              label: Text('Save Attendance (${classStudents.length})'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountStat extends StatelessWidget {
  const _CountStat(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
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
