import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/memory/local_demo_data.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/models/homework_item.dart';
import '../shared/access_denied_view.dart';

/// Create or edit a [HomeworkItem] with draft/publish control.
class HomeworkFormScreen extends StatefulWidget {
  const HomeworkFormScreen({
    super.key,
    this.existingItem,
  });

  final HomeworkItem? existingItem;

  bool get isEditing => existingItem != null;

  @override
  State<HomeworkFormScreen> createState() => _HomeworkFormScreenState();
}

class _HomeworkFormScreenState extends State<HomeworkFormScreen> {
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _instructionsController = TextEditingController();

  String? _selectedClassId;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  bool _isPublished = true;
  bool _initialized = false;
  String? _errorBanner;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final user = AppScope.of(context).currentUser!;
    final classes = user.isTeacher
        ? (user.authorizedClassIds.toList()..sort())
        : LocalDemoData.standardClasses.map((e) => e.$1).toList();

    final existing = widget.existingItem;
    _titleController.text = existing?.title ?? '';
    _subjectController.text = existing?.subject ?? '';
    _descriptionController.text = existing?.description ?? '';
    _instructionsController.text = existing?.instructions ?? '';
    _selectedClassId =
        existing?.classId ?? (classes.isNotEmpty ? classes.first : null);
    _dueDate = existing?.dueDate ?? DateTime.now().add(const Duration(days: 7));
    _isPublished = existing?.isPublished ?? true;
    _initialized = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  void _save() {
    setState(() => _errorBanner = null);
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (_selectedClassId == null) {
      setState(() => _errorBanner = 'Select an authorized class.');
      return;
    }

    final existing = widget.existingItem;
    final item = HomeworkItem(
      id: existing?.id ?? 'HW-${DateTime.now().microsecondsSinceEpoch}',
      classId: _selectedClassId!,
      subject: _subjectController.text.trim(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      instructions: _instructionsController.text.trim(),
      dueDate: _dueDate,
      assignedByUserId: existing?.assignedByUserId ?? user.id,
      createdAt: existing?.createdAt ?? DateTime.now(),
      isPublished: _isPublished,
      isDemoData: existing?.isDemoData ?? false,
    );

    try {
      if (widget.isEditing) {
        controller.updateHomework(item);
      } else {
        controller.addHomework(item);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item.isPublished
                ? 'Homework published to ${item.classId}.'
                : 'Homework saved as draft (hidden from students and parents).',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      setState(() => _errorBanner = e.message);
    } on AccessDeniedException catch (e) {
      setState(() => _errorBanner = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).currentUser!;
    if (!user.isAdmin && !user.isTeacher) {
      return Scaffold(
        appBar: AppBar(title: const Text('Homework')),
        body: const AccessDeniedView(moduleName: 'Homework Management'),
      );
    }

    final classes = user.isTeacher
        ? (user.authorizedClassIds.toList()..sort())
        : LocalDemoData.standardClasses.map((e) => e.$1).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Homework' : 'New Homework'),
      ),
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
                          (id) => DropdownMenuItem(value: id, child: Text(id)),
                        )
                        .toList(),
                    onChanged: widget.isEditing
                        ? null
                        : (val) => setState(() => _selectedClassId = val),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title *',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _subjectController,
                    decoration: const InputDecoration(
                      labelText: 'Subject *',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _instructionsController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Instructions (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_rounded),
                    title: Text('Due Date: ${_formatDate(_dueDate)}'),
                    trailing: TextButton(
                      onPressed: _pickDueDate,
                      child: const Text('Change'),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Publish to Students & Parents'),
                    subtitle: const Text(
                      'When off, saved as draft and hidden from students/parents.',
                    ),
                    value: _isPublished,
                    onChanged: (val) => setState(() => _isPublished = val),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(widget.isEditing ? 'Save Changes' : 'Save Homework'),
          ),
        ],
      ),
    );
  }
}
