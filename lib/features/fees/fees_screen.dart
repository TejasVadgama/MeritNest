import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/models/fee_record.dart';
import '../shared/access_denied_view.dart';

/// Reliable Fee Record Management screen (no fake online payments).
///
/// - Admin/HOD: create, edit, update status, filter by student/class/status,
///   review fee summaries.
/// - Student & Parent: read-only permitted fee records.
/// - Teacher: strictly denied.
class FeesScreen extends StatefulWidget {
  const FeesScreen({super.key});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  String _selectedClass = 'All';
  String _selectedStudent = 'All';
  FeeStatus? _selectedStatus;

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> _openFeeForm({FeeRecord? existing}) async {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final students = controller.studentRepository.listVisibleTo(user);

    if (students.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No student records available.')),
      );
      return;
    }

    String? studentId = existing?.studentId ?? students.first.id;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final termCtrl = TextEditingController(text: existing?.term ?? '');
    final dueCtrl = TextEditingController(
      text: existing != null ? existing.amountDue.toStringAsFixed(0) : '',
    );
    final paidCtrl = TextEditingController(
      text: existing != null ? existing.amountPaid.toStringAsFixed(0) : '0',
    );
    final receiptCtrl =
        TextEditingController(text: existing?.receiptNumber ?? '');
    var dueDate =
        existing?.dueDate ?? DateTime.now().add(const Duration(days: 30));
    var status = existing?.status ?? FeeStatus.pending;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Fee Record' : 'Edit Fee Record'),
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
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Fee Title *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: termCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Term (optional)'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dueCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'Amount Due *'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: paidCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'Amount Paid *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<FeeStatus>(
                  initialValue: status,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status *'),
                  items: FeeStatus.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => status = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: receiptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Receipt Ref (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_rounded, size: 18),
                  title: Text('Due: ${_formatDate(dueDate)}'),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: dueDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setDialogState(() => dueDate = picked);
                      }
                    },
                    child: const Text('Change'),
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
                final amountDue = double.tryParse(dueCtrl.text.trim());
                final amountPaid = double.tryParse(paidCtrl.text.trim());
                if (amountDue == null || amountPaid == null) {
                  setDialogState(
                    () => error = 'Enter valid numeric fee amounts.',
                  );
                  return;
                }
                final record = FeeRecord(
                  id: existing?.id ??
                      'FEE-${DateTime.now().microsecondsSinceEpoch}',
                  studentId: existing?.studentId ?? studentId!,
                  title: titleCtrl.text.trim(),
                  amountDue: amountDue,
                  amountPaid: amountPaid,
                  dueDate: dueDate,
                  status: status,
                  term: termCtrl.text.trim(),
                  receiptNumber: receiptCtrl.text.trim().isEmpty
                      ? null
                      : receiptCtrl.text.trim(),
                  isDemoData: existing?.isDemoData ?? false,
                );
                try {
                  if (existing == null) {
                    controller.addFeeRecord(record);
                  } else {
                    controller.updateFeeRecord(record);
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
    termCtrl.dispose();
    dueCtrl.dispose();
    paidCtrl.dispose();
    receiptCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (user.isTeacher) {
      return const AccessDeniedView(moduleName: 'Fee Records');
    }

    final canManage = AccessPolicy.canManageFees(user);
    final allRecords = controller.feeRepository.listVisibleTo(user);
    final allStudents = controller.studentRepository.listVisibleTo(user);
    final classByStudent = {for (final s in allStudents) s.id: s.classId};

    final classes = <String>{
      'All',
      ...allRecords
          .map((r) => classByStudent[r.studentId])
          .whereType<String>(),
    }.toList()
      ..sort();
    final students = <String>{'All', ...allRecords.map((r) => r.studentId)}
        .toList()
      ..sort();

    if (!classes.contains(_selectedClass)) _selectedClass = 'All';
    if (!students.contains(_selectedStudent)) _selectedStudent = 'All';

    final filtered = allRecords.where((r) {
      if (_selectedClass != 'All' &&
          classByStudent[r.studentId] != _selectedClass) {
        return false;
      }
      if (_selectedStudent != 'All' && r.studentId != _selectedStudent) {
        return false;
      }
      if (_selectedStatus != null && r.status != _selectedStatus) return false;
      return true;
    }).toList();

    final totalDue =
        filtered.fold<double>(0, (sum, r) => sum + r.amountDue);
    final totalPaid =
        filtered.fold<double>(0, (sum, r) => sum + r.amountPaid);
    final totalBalance =
        filtered.fold<double>(0, (sum, r) => sum + r.balance);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openFeeForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Fee'),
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
            title: 'Fee Records & Status',
            subtitle: canManage
                ? 'Manage fee ledgers (no online payment gateway)'
                : 'Read-only fee status for your account',
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.warningBg,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Text(
                'Record management only — online payments are not connected.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (canManage) ...[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                SizedBox(
                  width: 140,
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
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedClass = v);
                    },
                  ),
                ),
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedStudent,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Student',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: students
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedStudent = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _selectedStatus == null,
                  onSelected: (_) => setState(() => _selectedStatus = null),
                ),
                ...FeeStatus.values.map(
                  (status) => ChoiceChip(
                    label: Text(status.label),
                    selected: _selectedStatus == status,
                    onSelected: (_) =>
                        setState(() => _selectedStatus = status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _FeeStat('Due', totalDue.toStringAsFixed(0)),
                  _FeeStat('Paid', totalPaid.toStringAsFixed(0),
                      color: AppColors.success),
                  _FeeStat('Balance', totalBalance.toStringAsFixed(0),
                      color: totalBalance > 0
                          ? AppColors.warning
                          : AppColors.success),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (filtered.isEmpty)
            const EmptyStateCard(
              icon: Icons.account_balance_wallet_rounded,
              title: 'No Fee Records',
              message: 'No fee records match your current selection.',
            )
          else
            ...filtered.map((record) {
              final student = controller.studentRepository
                  .findById(user, record.studentId);
              final statusColor = switch (record.status) {
                FeeStatus.paid => AppColors.success,
                FeeStatus.partial => AppColors.warning,
                FeeStatus.pending => AppColors.info,
                FeeStatus.overdue => AppColors.danger,
              };
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: canManage
                        ? () => _openFeeForm(existing: record)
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
                                  record.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${student?.fullName ?? record.studentId} • Due ${_formatDate(record.dueDate)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                                Text(
                                  'Paid ${record.amountPaid.toStringAsFixed(0)} of ${record.amountDue.toStringAsFixed(0)}'
                                  '${record.receiptNumber != null ? ' • Ref: ${record.receiptNumber}' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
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
                              Text(
                                'Bal: ${record.balance.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.bodySmall,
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

class _FeeStat extends StatelessWidget {
  const _FeeStat(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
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
