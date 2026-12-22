import '../enums/evaluation_enums.dart';

/// Structured faculty evaluation pairing optional criteria scores with emoji feedback.
///
/// Snapshot fields ([appliedPolicyVersion], [recordedTier]) ensure that future
/// policy updates never silently recalculate historical evaluations.
class FacultyEvaluation {
  const FacultyEvaluation({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.evaluatorUserId,
    required this.term,
    required this.createdAt,
    required this.status,
    this.criteriaScores = const {},
    this.emojiFeedback,
    this.comments = '',
    this.visibleToParent = true,
    this.appliedPolicyVersion,
    this.recordedTier,
  });

  final String id;
  final String studentId;
  final String classId;
  final String evaluatorUserId;
  final String term;
  final DateTime createdAt;
  final EvaluationStatus status;

  /// Map of criterion ID -> normalized score (0.0 to 100.0).
  /// Empty or missing required entries prevent final tier classification.
  final Map<String, double> criteriaScores;

  /// Emoji-based performance feedback selected by faculty.
  final EmojiRating? emojiFeedback;

  final String comments;
  final bool visibleToParent;

  /// Policy version used at the time of evaluation (historical snapshot).
  final int? appliedPolicyVersion;

  /// Tier snapshot recorded at evaluation time; not silently rewritten later.
  final PerformanceTier? recordedTier;
}
