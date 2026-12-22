/// Configurable evaluation criterion within a [ClassificationConfig].
class EvaluationCriterion {
  const EvaluationCriterion({
    required this.id,
    required this.name,
    this.description = '',
    this.maxScore = 100,
    this.isRequired = true,
    this.weight,
  });

  final String id;
  final String name;
  final String description;

  /// Maximum raw score scale for this criterion (must be > 0).
  final double maxScore;

  /// If true, missing this criterion marks an evaluation as Incomplete.
  final bool isRequired;

  /// Optional relative weight. If null/omitted across all criteria, equal
  /// weighting is used.
  final double? weight;

  EvaluationCriterion copyWith({
    String? id,
    String? name,
    String? description,
    double? maxScore,
    bool? isRequired,
    double? weight,
    bool clearWeight = false,
  }) {
    return EvaluationCriterion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      maxScore: maxScore ?? this.maxScore,
      isRequired: isRequired ?? this.isRequired,
      weight: clearWeight ? null : (weight ?? this.weight),
    );
  }
}

/// Institution-configurable policy for Bronze / Silver / Gold classification.
///
/// No unapproved thresholds are hardcoded: defaults are unapproved and null
/// until an Admin/HOD explicitly configures and approves the formula.
class ClassificationConfig {
  const ClassificationConfig({
    this.policyVersion = 1,
    this.policyName = 'Institutional Policy',
    this.isApproved = false,
    this.approvedByUserId,
    this.approvedAt,
    this.criteria = const [],
    this.requiredCriteriaIds = const {},
    this.goldMinScore,
    this.silverMinScore,
    this.bronzeMinScore,
    this.criteriaWeights = const {},
  });

  final int policyVersion;
  final String policyName;
  final bool isApproved;
  final String? approvedByUserId;
  final DateTime? approvedAt;

  /// Structured criteria definitions (name, scale, required, optional weight).
  final List<EvaluationCriterion> criteria;

  /// Criteria IDs that must all be present before an evaluation is complete.
  final Set<String> requiredCriteriaIds;

  /// Thresholds on a 0–100 normalized scale. Nullable until approved.
  final double? goldMinScore;
  final double? silverMinScore;
  final double? bronzeMinScore;

  /// Optional per-criterion weights (defaults to equal weighting if empty).
  final Map<String, double> criteriaWeights;

  bool get hasValidThresholds {
    final g = goldMinScore;
    final s = silverMinScore;
    final b = bronzeMinScore;
    if (g == null || s == null || b == null) return false;
    return g <= 100 && b >= 0 && g >= s && s >= b;
  }

  bool get isReadyForClassification => isApproved && hasValidThresholds;

  /// Returns human-readable validation errors for policy editing and approval.
  List<String> validate() {
    final errors = <String>[];

    if (policyName.trim().isEmpty) {
      errors.add('Policy name is required.');
    }

    final seenIds = <String>{};
    var hasWeightedCriterion = false;
    double weightSum = 0;

    for (final c in criteria) {
      if (c.id.trim().isEmpty) {
        errors.add('Each criterion must have a valid ID.');
      } else if (!seenIds.add(c.id.trim())) {
        errors.add('Duplicate criterion ID "${c.id}".');
      }
      if (c.name.trim().isEmpty) {
        errors.add('Each criterion must have a name.');
      }
      if (c.maxScore <= 0) {
        errors.add('Criterion "${c.name}" must have a score scale greater than 0.');
      }
      if (c.weight != null) {
        hasWeightedCriterion = true;
        if (c.weight! <= 0) {
          errors.add('Weight for "${c.name}" must be greater than 0.');
        } else {
          weightSum += c.weight!;
        }
      }
    }

    if (hasWeightedCriterion) {
      for (final c in criteria) {
        if (c.weight == null) {
          errors.add(
            'When using criterion weights, specify a weight for "${c.name}" or clear all weights for equal weighting.',
          );
        }
      }
      if (weightSum <= 0) {
        errors.add('Total criterion weight must be greater than 0.');
      }
    }

    final anyThresholdSet =
        goldMinScore != null || silverMinScore != null || bronzeMinScore != null;
    if (anyThresholdSet || isApproved) {
      if (goldMinScore == null ||
          silverMinScore == null ||
          bronzeMinScore == null) {
        errors.add('Gold, Silver, and Bronze thresholds must all be provided.');
      } else {
        if (bronzeMinScore! < 0 || goldMinScore! > 100) {
          errors.add('Thresholds must be within 0 to 100.');
        }
        if (goldMinScore! < silverMinScore!) {
          errors.add('Gold threshold must be greater than or equal to Silver.');
        }
        if (silverMinScore! < bronzeMinScore!) {
          errors.add('Silver threshold must be greater than or equal to Bronze.');
        }
      }
    }

    if (isApproved && criteria.isEmpty) {
      errors.add('Add at least one evaluation criterion before approving policy.');
    }

    return errors;
  }

  ClassificationConfig copyWith({
    int? policyVersion,
    String? policyName,
    bool? isApproved,
    String? approvedByUserId,
    DateTime? approvedAt,
    bool clearApproval = false,
    List<EvaluationCriterion>? criteria,
    Set<String>? requiredCriteriaIds,
    double? goldMinScore,
    double? silverMinScore,
    double? bronzeMinScore,
    bool clearThresholds = false,
    Map<String, double>? criteriaWeights,
  }) {
    return ClassificationConfig(
      policyVersion: policyVersion ?? this.policyVersion,
      policyName: policyName ?? this.policyName,
      isApproved: isApproved ?? this.isApproved,
      approvedByUserId:
          clearApproval ? null : (approvedByUserId ?? this.approvedByUserId),
      approvedAt: clearApproval ? null : (approvedAt ?? this.approvedAt),
      criteria: criteria ?? this.criteria,
      requiredCriteriaIds: requiredCriteriaIds ?? this.requiredCriteriaIds,
      goldMinScore:
          clearThresholds ? null : (goldMinScore ?? this.goldMinScore),
      silverMinScore:
          clearThresholds ? null : (silverMinScore ?? this.silverMinScore),
      bronzeMinScore:
          clearThresholds ? null : (bronzeMinScore ?? this.bronzeMinScore),
      criteriaWeights: criteriaWeights ?? this.criteriaWeights,
    );
  }
}
