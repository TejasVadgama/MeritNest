import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/memory/local_demo_data.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/models/student_profile.dart';
import '../shared/access_denied_view.dart';

/// Add or edit a [StudentProfile] with field-level validation.
///
/// Only authorized Admin/HOD users may submit changes.
class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({
    super.key,
    this.existingStudent,
  });

  final StudentProfile? existingStudent;

  bool get isEditing => existingStudent != null;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _rollController;
  late final TextEditingController _sectionController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _guardianNameController;
  late final TextEditingController _guardianRelationController;
  late final TextEditingController _guardianContactController;

  late String _selectedClassId;
  late bool _isActive;
  String? _errorBanner;

  @override
  void initState() {
    super.initState();
    final s = widget.existingStudent;
    _idController = TextEditingController(text: s?.id ?? '');
    _nameController = TextEditingController(text: s?.fullName ?? '');
    _rollController = TextEditingController(text: s?.enrollmentNumber ?? '');
    _sectionController = TextEditingController(text: s?.section ?? 'A');
    _emailController = TextEditingController(text: s?.email ?? '');
    _phoneController = TextEditingController(text: s?.contactPhone ?? '');
    _guardianNameController = TextEditingController(text: s?.guardianName ?? '');
    _guardianRelationController =
        TextEditingController(text: s?.guardianRelationship ?? '');
    _guardianContactController =
        TextEditingController(text: s?.guardianContact ?? '');
    _selectedClassId = s?.classId ?? LocalDemoData.standardClasses.first.$1;
    _isActive = s?.isActive ?? true;
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _rollController.dispose();
    _sectionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _guardianNameController.dispose();
    _guardianRelationController.dispose();
    _guardianContactController.dispose();
    super.dispose();
  }

  String _classNameForId(String classId) {
    for (final entry in LocalDemoData.standardClasses) {
      if (entry.$1 == classId) return entry.$2;
    }
    return widget.existingStudent?.className ?? 'Class';
  }

  String? _validateOptionalEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  void _save() {
    setState(() => _errorBanner = null);
    if (!_formKey.currentState!.validate()) return;

    final controller = AppScope.of(context);
    final profile = StudentProfile(
      id: _idController.text.trim(),
      fullName: _nameController.text.trim(),
      enrollmentNumber: _rollController.text.trim(),
      classId: _selectedClassId,
      className: _classNameForId(_selectedClassId),
      section: _sectionController.text.trim().toUpperCase(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      contactPhone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      guardianName: _guardianNameController.text.trim().isEmpty
          ? null
          : _guardianNameController.text.trim(),
      guardianRelationship: _guardianRelationController.text.trim().isEmpty
          ? null
          : _guardianRelationController.text.trim(),
      guardianContact: _guardianContactController.text.trim().isEmpty
          ? null
          : _guardianContactController.text.trim(),
      guardianIds: widget.existingStudent?.guardianIds ?? const {},
      isActive: _isActive,
      isDemoData: widget.existingStudent?.isDemoData ?? false,
    );

    try {
      if (widget.isEditing) {
        controller.updateStudent(profile);
      } else {
        controller.addStudent(profile);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      setState(() => _errorBanner = e.message);
    } on AccessDeniedException catch (e) {
      setState(() => _errorBanner = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).currentUser!;
    if (!AccessPolicy.canManageStudents(user)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Record')),
        body: const AccessDeniedView(moduleName: 'Student Management'),
      );
    }

    final classOptions = <String, String>{
      for (final c in LocalDemoData.standardClasses) c.$1: '${c.$2} (${c.$1})',
      if (widget.existingStudent != null)
        widget.existingStudent!.classId:
            '${widget.existingStudent!.className} (${widget.existingStudent!.classId})',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Student' : 'Add Student'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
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
                    Text(
                      'Identity & Enrollment',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _idController,
                      enabled: !widget.isEditing,
                      decoration: const InputDecoration(
                        labelText: 'Student ID *',
                        hintText: 'e.g., STU-2026-001',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Student ID is required.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Full name is required.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _rollController,
                      decoration: const InputDecoration(
                        labelText: 'Roll Number *',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Roll number is required.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedClassId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Class *',
                            ),
                            items: classOptions.entries
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e.key,
                                    child: Text(
                                      e.value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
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
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextFormField(
                            controller: _sectionController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Section',
                              hintText: 'A',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active Student Record'),
                      subtitle: const Text(
                        'Inactive records are retained for historical audit.',
                      ),
                      value: _isActive,
                      onChanged: (val) => setState(() => _isActive = val),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Contact & Guardian Details',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Student Email (optional)',
                      ),
                      validator: _validateOptionalEmail,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _guardianNameController,
                      decoration: const InputDecoration(
                        labelText: 'Parent / Guardian Name (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _guardianRelationController,
                      decoration: const InputDecoration(
                        labelText: 'Relationship (optional)',
                        hintText: 'e.g., Mother, Father, Guardian',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _guardianContactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Guardian Contact (optional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(widget.isEditing ? 'Save Changes' : 'Create Student'),
            ),
          ],
        ),
      ),
    );
  }
}
