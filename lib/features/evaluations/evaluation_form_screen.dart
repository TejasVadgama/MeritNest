import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/emoji_feedback.dart';
import '../../core/widgets/tier_badge.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/student_profile.dart';
import '../shared/access_denied_view.dart';

/// Structured faculty evaluation form supporting Draft and Submit workflows.
///
/// Uses the active [ClassificationConfig] criteria & scales without inventing
/// thresholds. Missing required criteria produce [EvaluationStatus.incomplete]
/// and never default to Bronze.
class EvaluationFormScreen extends StatefulWidget {
  const EvaluationFormScreen({
    super.key,
    this.existingEvaluation,
  });

  final FacultyEvaluation? existingEvaluation;

  bool get isEditing => existingEvaluation != null;

  @override
  State<EvaluationFormScreen> createState() => _EvaluationFormScreenState();
}

class _EvaluationFormScreenState extends State<EvaluationFormScreen> {
  final _termController = TextEditingController();
  final _commentsController = TextEditingController();
  final Map<String, TextEditingController> _scoreControllers = {};

  String? _selectedStudentId;
  EmojiRating? _emojiFeedback;
  bool _visibleToParent = true;
  bool _initialized = false;
  String? _errorBanner;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final config = controller.evaluationRepository.config;
    final students = controller.studentRepository
        .listVisibleTo(user, includeInactive: false);

    final existing = widget.existingEvaluation;
    _selectedStudentId =
        existing?.studentId ?? (students.isNotEmpty ? students.first.id : null);
    _termController.text = existing?.term ?? '';
    _commentsController.text = existing?.comments ?? '';
    _emojiFeedback = existing?.emojiFeedback;
    _visibleToParent = existing?.visibleToParent ?? true;

    for (final c in config.criteria) {
      final normalized = existing?.criteriaScores[c.id];
      final raw = normalized != null ? (normalized / 100.0) * c.maxScore : null;
      _scoreControllers[c.id] = TextEditingController(
        text: raw != null ? raw.toStringAsFixed(raw % 1 == 0 ? 0 : 1) : '',
      );
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _termController.dispose();
    _commentsController.dispose();
    for (final ctrl in _scoreControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _save({required bool asDraft}) {
    setState(() => _errorBanner = null);
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final config = controller.evaluationRepository.config;

    if (_selectedStudentId == null) {
      setState(() => _errorBanner = 'Select an authorized active student.');
      return;
    }

    final student =
        controller.studentRepository.findById(user, _selectedStudentId!);
    if (student == null) {
      setState(() => _errorBanner = 'Selected student is not authorized.');
      return;
    }

    final term = _termController.text.trim();
    if (term.isEmpty) {
      setState(() => _errorBanner = 'Assessment period / term is required.');
      return;
    }

    final normalizedScores = <String, double>{};
    for (final c in config.criteria) {
      final rawText = _scoreControllers[c.id]?.text.trim() ?? '';
      if (rawText.isEmpty) continue;
      final parsed = double.tryParse(rawText);
      if (parsed == null || parsed < 0 || parsed > c.maxScore) {
        setState(
          () => _errorBanner =
              'Score for "${c.name}" must be between 0 and ${c.maxScore}.',
        );
        return;
      }
      normalizedScores[c.id] = (parsed / c.maxScore) * 100.0;
    }

    final missingRequired = config.requiredCriteriaIds
        .where((id) => !normalizedScores.containsKey(id))
        .toSet();

    final status = asDraft
        ? EvaluationStatus.draft
        : (missingRequired.isNotEmpty || normalizedScores.isEmpty)
            ? EvaluationStatus.incomplete
            : EvaluationStatus.completed;

    final existing = widget.existingEvaluation;
    final evaluation = FacultyEvaluation(
      id: existing?.id ?? 'EVAL-${DateTime.now().microsecondsSinceEpoch}',
      studentId: student.id,
      classId: student.classId,
      evaluatorUserId: user.id,
      term: term,
      createdAt: existing?.createdAt ?? DateTime.now(),
      status: status,
      criteriaScores: normalizedScores,
      emojiFeedback: _emojiFeedback,
      comments: _commentsController.text.trim(),
      visibleToParent: _visibleToParent,
      isDemoData: existing?.isDemoData ?? false,
    );

    try {
      final saved = controller.saveEvaluation(
        evaluation: evaluation,
        isUpdate: widget.isEditing,
      );
      if (!mounted) return;
      final message = asDraft
          ? 'Saved as Draft (hidden from student and parent).'
          : saved.status == EvaluationStatus.incomplete
              ? 'Submitted as Incomplete (missing required criteria — never assigned Bronze).'
              : 'Evaluation submitted (${saved.recordedTier?.label ?? 'Recorded'}).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      Navigator.of(context).pop(true);
    } on AccessDeniedException catch (e) {
      setState(() => _errorBanner = e.message);
    } on ValidationException catch (e) {
      setState(() => _errorBanner = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (!user.isAdmin && !user.isTeacher) {
      return Scaffold(
        appBar: AppBar(title: const Text('Faculty Evaluation')),
        body: const AccessDeniedView(moduleName: 'Faculty Evaluation Entry'),
      );
    }

    final students = controller.studentRepository
        .listVisibleTo(user, includeInactive: false);
    final config = controller.evaluationRepository.config;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Evaluation' : 'New Evaluation'),
      ),
      body: students.isEmpty
          ? const AccessDeniedView(
              moduleName:
                  'Faculty Evaluation (no active authorized students found)',
            )
          : ListView(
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
                          color:
                              Theme.of(context).colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Card(
                  color: config.isReadyForClassification
                      ? AppColors.successBg
                      : AppColors.warningBg,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          config.isReadyForClassification
                              ? Icons.verified_rounded
                              : Icons.info_outline_rounded,
                          size: 18,
                          color: config.isReadyForClassification
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            config.isReadyForClassification
                                ? 'Policy v${config.policyVersion} approved — complete evaluations will be classified using configured thresholds.'
                                : 'Policy is unconfigured/unapproved. Completed evaluations will record "Policy Unconfigured" without inventing thresholds.',
                            style: TextStyle(
                              fontSize: 12,
                              color: config.isReadyForClassification
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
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
                          'Student & Assessment Period',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedStudentId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Authorized Student *',
                          ),
                          items: students
                              .map(
                                (StudentProfile s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(
                                    '${s.fullName} (${s.classLabel})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: widget.isEditing
                              ? null
                              : (val) =>
                                  setState(() => _selectedStudentId = val),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _termController,
                          decoration: const InputDecoration(
                            labelText: 'Assessment Period / Term *',
                            hintText: 'e.g., Term 1 2026',
                          ),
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
                          'Configured Evaluation Criteria',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (config.criteria.isEmpty)
                          const Text(
                            'No criteria configured in the active policy yet. '
                            'You may still save a draft or incomplete evaluation with feedback.',
                          )
                        else
                          ...config.criteria.map(
                            (EvaluationCriterion c) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.md),
                              child: TextField(
                                controller: _scoreControllers[c.id],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText:
                                      '${c.name}${c.isRequired ? ' *' : ''}',
                                  helperText:
                                      'Scale: 0–${c.maxScore}${c.weight != null ? ' • Weight: ${c.weight}' : ' • Equal weight'}',
                                ),
                              ),
                            ),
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
                          'Emoji Feedback & Notes',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        EmojiFeedbackPicker(
                          selected: _emojiFeedback,
                          onChanged: (rating) =>
                              setState(() => _emojiFeedback = rating),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _commentsController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Faculty Feedback Comments',
                            hintText:
                                'Constructive academic feedback and next steps',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Visible to Linked Parent'),
                          subtitle: const Text(
                            'Draft evaluations are always hidden from students and parents.',
                          ),
                          value: _visibleToParent,
                          onChanged: (val) =>
                              setState(() => _visibleToParent = val),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    TierBadge(tier: PerformanceTier.incomplete),
                    TierBadge(tier: PerformanceTier.unconfigured),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _save(asDraft: true),
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Save Draft'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _save(asDraft: false),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Submit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
    );
  }
}
