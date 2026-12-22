import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tier_badge.dart';
import '../../data/memory/local_repositories.dart';
import '../../domain/enums/evaluation_enums.dart';
import '../../domain/models/classification_config.dart';
import '../shared/access_denied_view.dart';

/// Admin/HOD interface for configuring evaluation criteria, score scales,
/// optional weights, Bronze/Silver/Gold thresholds, and explicit approval.
///
/// Historical evaluations are NEVER silently recalculated when policy changes.
class ClassificationPolicyScreen extends StatefulWidget {
  const ClassificationPolicyScreen({super.key});

  @override
  State<ClassificationPolicyScreen> createState() =>
      _ClassificationPolicyScreenState();
}

class _ClassificationPolicyScreenState
    extends State<ClassificationPolicyScreen> {
  final _nameController = TextEditingController();
  final _goldController = TextEditingController();
  final _silverController = TextEditingController();
  final _bronzeController = TextEditingController();

  List<EvaluationCriterion> _criteria = [];
  bool _isApproved = false;
  bool _initialized = false;
  List<String> _validationErrors = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final config = AppScope.of(context).evaluationRepository.config;
    _nameController.text = config.policyName;
    _goldController.text = config.goldMinScore?.toString() ?? '';
    _silverController.text = config.silverMinScore?.toString() ?? '';
    _bronzeController.text = config.bronzeMinScore?.toString() ?? '';
    _criteria = List<EvaluationCriterion>.from(config.criteria);
    _isApproved = config.isApproved;
    _initialized = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goldController.dispose();
    _silverController.dispose();
    _bronzeController.dispose();
    super.dispose();
  }

  double? _parseNullableDouble(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  Future<void> _showCriterionDialog({int? editIndex}) async {
    final existing = editIndex != null ? _criteria[editIndex] : null;
    final idCtrl = TextEditingController(
      text: existing?.id ?? 'crit_${_criteria.length + 1}',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final maxScoreCtrl = TextEditingController(
      text: (existing?.maxScore ?? 100).toString(),
    );
    final weightCtrl = TextEditingController(
      text: existing?.weight?.toString() ?? '',
    );
    var isRequired = existing?.isRequired ?? true;
    String? dialogError;

    final saved = await showDialog<EvaluationCriterion>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Criterion' : 'Edit Criterion'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (dialogError != null) ...[
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                TextField(
                  controller: idCtrl,
                  decoration: const InputDecoration(labelText: 'Criterion ID *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Criterion Name *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: maxScoreCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Max Score Scale *',
                    hintText: 'e.g., 100 or 20',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: weightCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Optional Weight',
                    hintText: 'Leave blank for equal weighting',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Required for completion'),
                  value: isRequired,
                  onChanged: (v) => setDialogState(() => isRequired = v),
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
                final id = idCtrl.text.trim();
                final name = nameCtrl.text.trim();
                final maxScore = double.tryParse(maxScoreCtrl.text.trim());
                final weightRaw = weightCtrl.text.trim();
                final weight =
                    weightRaw.isEmpty ? null : double.tryParse(weightRaw);

                if (id.isEmpty || name.isEmpty) {
                  setDialogState(
                    () => dialogError = 'Criterion ID and Name are required.',
                  );
                  return;
                }
                if (maxScore == null || maxScore <= 0) {
                  setDialogState(
                    () => dialogError = 'Max score scale must be greater than 0.',
                  );
                  return;
                }
                if (weightRaw.isNotEmpty && (weight == null || weight <= 0)) {
                  setDialogState(
                    () => dialogError = 'Weight must be a positive number.',
                  );
                  return;
                }
                Navigator.of(ctx).pop(
                  EvaluationCriterion(
                    id: id,
                    name: name,
                    description: descCtrl.text.trim(),
                    maxScore: maxScore,
                    isRequired: isRequired,
                    weight: weight,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    idCtrl.dispose();
    nameCtrl.dispose();
    descCtrl.dispose();
    maxScoreCtrl.dispose();
    weightCtrl.dispose();

    if (saved != null) {
      setState(() {
        if (editIndex != null) {
          _criteria[editIndex] = saved;
        } else {
          _criteria.add(saved);
        }
      });
    }
  }

  void _savePolicy() {
    final rawGold = _goldController.text.trim();
    final rawSilver = _silverController.text.trim();
    final rawBronze = _bronzeController.text.trim();

    final parseErrors = <String>[];
    if (rawGold.isNotEmpty && _parseNullableDouble(rawGold) == null) {
      parseErrors.add('Gold threshold must be a valid number.');
    }
    if (rawSilver.isNotEmpty && _parseNullableDouble(rawSilver) == null) {
      parseErrors.add('Silver threshold must be a valid number.');
    }
    if (rawBronze.isNotEmpty && _parseNullableDouble(rawBronze) == null) {
      parseErrors.add('Bronze threshold must be a valid number.');
    }
    if (parseErrors.isNotEmpty) {
      setState(() => _validationErrors = parseErrors);
      return;
    }

    final controller = AppScope.of(context);
    final current = controller.evaluationRepository.config;

    final next = ClassificationConfig(
      policyVersion: current.policyVersion,
      policyName: _nameController.text.trim(),
      isApproved: _isApproved,
      criteria: List.unmodifiable(_criteria),
      requiredCriteriaIds:
          _criteria.where((c) => c.isRequired).map((c) => c.id).toSet(),
      goldMinScore: _parseNullableDouble(rawGold),
      silverMinScore: _parseNullableDouble(rawSilver),
      bronzeMinScore: _parseNullableDouble(rawBronze),
      criteriaWeights: {
        for (final c in _criteria)
          if (c.weight != null) c.id: c.weight!,
      },
    );

    final errors = next.validate();
    if (errors.isNotEmpty) {
      setState(() => _validationErrors = errors);
      return;
    }

    try {
      controller.updateClassificationConfig(next);
      setState(() => _validationErrors = []);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            next.isApproved
                ? 'Approved policy saved (v${controller.evaluationRepository.config.policyVersion}). Historical evaluations unchanged.'
                : 'Draft policy saved as unconfigured (v${controller.evaluationRepository.config.policyVersion}).',
          ),
        ),
      );
    } on ValidationException catch (e) {
      setState(() => _validationErrors = [e.message]);
    } on AccessDeniedException catch (e) {
      setState(() => _validationErrors = [e.message]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (!AccessPolicy.canConfigureClassificationPolicy(user)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Classification Policy')),
        body: const AccessDeniedView(moduleName: 'Classification Policy Editor'),
      );
    }

    final current = controller.evaluationRepository.config;
    final history = controller.evaluationRepository.policyHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classification Policy'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionHeader(
            title: 'Policy Version ${current.policyVersion}',
            subtitle:
                'Configure criteria, score scales, weights & approval status',
            trailing: PolicyStatusBadge(
              isApproved: current.isReadyForClassification,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.warningBg,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, size: 18, color: AppColors.warning),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Incomplete evaluations never automatically become Bronze. '
                      'Saving a new policy version will NOT silently recalculate historical evaluations.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_validationErrors.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _validationErrors
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $e',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Policy Details & Thresholds (0–100)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Policy Name *',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _goldController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Gold',
                            helperText: 'Min %',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _silverController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Silver',
                            helperText: 'Min %',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _bronzeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Bronze',
                            helperText: 'Min %',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Explicitly Approved by Admin/HOD'),
                    subtitle: const Text(
                      'When off, evaluations remain "Policy Unconfigured".',
                    ),
                    value: _isApproved,
                    onChanged: (val) => setState(() => _isApproved = val),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Evaluation Criteria (${_criteria.length})',
            subtitle: 'Optional weights — leave blank for equal weighting',
            trailing: TextButton.icon(
              onPressed: () => _showCriterionDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_criteria.isEmpty)
            EmptyStateCard(
              icon: Icons.rule_rounded,
              title: 'No Criteria Configured',
              message:
                  'Add structured evaluation criteria before approving the institutional classification policy.',
              actionLabel: 'Add Criterion',
              onAction: () => _showCriterionDialog(),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < _criteria.length; i++) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      title: Text(
                        _criteria[i].name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'ID: ${_criteria[i].id} • Scale: 0–${_criteria[i].maxScore}'
                        '${_criteria[i].weight != null ? ' • Weight: ${_criteria[i].weight}' : ' • Equal weight'}'
                        '${_criteria[i].isRequired ? ' • Required' : ' • Optional'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit criterion',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _showCriterionDialog(editIndex: i),
                          ),
                          IconButton(
                            tooltip: 'Remove criterion',
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _criteria.removeAt(i)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          if (_validationErrors.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                _validationErrors.first,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          FilledButton.icon(
            onPressed: _savePolicy,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Save Policy Version'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(
            title: 'Tier Safeguards',
            subtitle: 'Built-in classification states',
          ),
          const SizedBox(height: AppSpacing.sm),
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              TierBadge(tier: PerformanceTier.incomplete),
              TierBadge(tier: PerformanceTier.unconfigured),
              TierBadge(tier: PerformanceTier.bronze),
              TierBadge(tier: PerformanceTier.silver),
              TierBadge(tier: PerformanceTier.gold),
            ],
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Policy Version History',
              subtitle: 'Audit trail of saved policy snapshots',
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < history.length; i++) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text(
                          'v${history[i].policyVersion}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      title: Text(history[i].policyName),
                      subtitle: Text(
                        '${history[i].criteria.length} criteria • '
                        '${history[i].isApproved ? 'Approved' : 'Unconfigured draft'}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
