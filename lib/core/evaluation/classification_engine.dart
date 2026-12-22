import '../../domain/enums/evaluation_enums.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';

/// Detailed result returned by [ClassificationEngine.classify].
class ClassificationResult {
  const ClassificationResult({
    required this.tier,
    required this.reason,
    this.weightedScore,
    this.missingCriteriaIds = const {},
  });

  final PerformanceTier tier;
  final String reason;
  final double? weightedScore;
  final Set<String> missingCriteriaIds;
}

/// Evaluates student performance without hardcoding unapproved thresholds.
///
/// Key guarantees:
/// 1. Incomplete evaluations NEVER default to Bronze.
/// 2. Unapproved or incomplete policies return [PerformanceTier.unconfigured].
class ClassificationEngine {
  const ClassificationEngine();

  ClassificationResult classify({
    required FacultyEvaluation evaluation,
    required ClassificationConfig config,
  }) {
    // Rule 1: Draft or explicitly incomplete evaluations are never classified.
    if (evaluation.status != EvaluationStatus.completed) {
      return const ClassificationResult(
        tier: PerformanceTier.incomplete,
        reason: 'Evaluation is not marked completed.',
      );
    }

    // Rule 2: Verify all required institutional criteria are present.
    final missing = config.requiredCriteriaIds
        .where((id) => !evaluation.criteriaScores.containsKey(id))
        .toSet();
    if (missing.isNotEmpty) {
      return ClassificationResult(
        tier: PerformanceTier.incomplete,
        reason: 'Missing required evaluation criteria.',
        missingCriteriaIds: missing,
      );
    }

    if (evaluation.criteriaScores.isEmpty) {
      return const ClassificationResult(
        tier: PerformanceTier.incomplete,
        reason: 'No criterion scores have been recorded yet.',
      );
    }

    // Compute normalized score (weighted if configured, equal otherwise).
    final score = _computeScore(evaluation.criteriaScores, config.criteriaWeights);

    // Rule 3: Never apply unapproved or missing thresholds.
    if (!config.isReadyForClassification) {
      return ClassificationResult(
        tier: PerformanceTier.unconfigured,
        reason:
            'Classification thresholds must be configured and approved by Admin/HOD.',
        weightedScore: score,
      );
    }

    final gold = config.goldMinScore!;
    final silver = config.silverMinScore!;
    final bronze = config.bronzeMinScore!;

    if (score >= gold) {
      return ClassificationResult(
        tier: PerformanceTier.gold,
        reason: 'Meets approved Gold threshold.',
        weightedScore: score,
      );
    }
    if (score >= silver) {
      return ClassificationResult(
        tier: PerformanceTier.silver,
        reason: 'Meets approved Silver threshold.',
        weightedScore: score,
      );
    }
    if (score >= bronze) {
      return ClassificationResult(
        tier: PerformanceTier.bronze,
        reason: 'Meets approved Bronze threshold.',
        weightedScore: score,
      );
    }

    return ClassificationResult(
      tier: PerformanceTier.belowThreshold,
      reason: 'Completed evaluation below approved Bronze threshold.',
      weightedScore: score,
    );
  }

  double _computeScore(
    Map<String, double> scores,
    Map<String, double> weights,
  ) {
    if (weights.isEmpty) {
      final total = scores.values.reduce((a, b) => a + b);
      return total / scores.length;
    }

    double weightedSum = 0;
    double totalWeight = 0;
    for (final entry in scores.entries) {
      final w = weights[entry.key] ?? 0;
      if (w > 0) {
        weightedSum += entry.value * w;
        totalWeight += w;
      }
    }

    if (totalWeight == 0) {
      final total = scores.values.reduce((a, b) => a + b);
      return total / scores.length;
    }
    return weightedSum / totalWeight;
  }
}
