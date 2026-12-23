import '../enums/evaluation_enums.dart';

/// Structured faculty evaluation pairing criteria scores with emoji feedback.
///
/// Snapshot fields ([appliedPolicyVersion], [recordedTier],
/// [recordedWeightedScore], [criteriaLabels]) ensure that future policy updates
/// never silently recalculate historical evaluations.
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
    this.criteriaLabels = const {},
    this.emojiFeedback,
    this.comments = '',
    this.visibleToParent = true,
    this.appliedPolicyVersion,
    this.recordedTier,
    this.recordedWeightedScore,
    this.isDemoData = false,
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

  /// Human-readable criterion names captured at evaluation time.
  final Map<String, String> criteriaLabels;

  /// Emoji-based performance feedback selected by faculty.
  final EmojiRating? emojiFeedback;

  final String comments;
  final bool visibleToParent;

  /// Policy version used at the time of evaluation (historical snapshot).
  final int? appliedPolicyVersion;

  /// Tier snapshot recorded at evaluation time; not silently rewritten later.
  final PerformanceTier? recordedTier;

  /// Weighted/normalized score snapshot recorded at evaluation time.
  final double? recordedWeightedScore;

  final bool isDemoData;

  bool get isReleased => status != EvaluationStatus.draft;

  FacultyEvaluation copyWith({
    String? id,
    String? studentId,
    String? classId,
    String? evaluatorUserId,
    String? term,
    DateTime? createdAt,
    EvaluationStatus? status,
    Map<String, double>? criteriaScores,
    Map<String, String>? criteriaLabels,
    EmojiRating? emojiFeedback,
    String? comments,
    bool? visibleToParent,
    int? appliedPolicyVersion,
    PerformanceTier? recordedTier,
    double? recordedWeightedScore,
    bool? isDemoData,
  }) {
    return FacultyEvaluation(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      classId: classId ?? this.classId,
      evaluatorUserId: evaluatorUserId ?? this.evaluatorUserId,
      term: term ?? this.term,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      criteriaScores: criteriaScores ?? this.criteriaScores,
      criteriaLabels: criteriaLabels ?? this.criteriaLabels,
      emojiFeedback: emojiFeedback ?? this.emojiFeedback,
      comments: comments ?? this.comments,
      visibleToParent: visibleToParent ?? this.visibleToParent,
      appliedPolicyVersion: appliedPolicyVersion ?? this.appliedPolicyVersion,
      recordedTier: recordedTier ?? this.recordedTier,
      recordedWeightedScore:
          recordedWeightedScore ?? this.recordedWeightedScore,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
