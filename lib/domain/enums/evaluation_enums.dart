/// Emoji-based feedback options paired with descriptive academic labels.
enum EmojiRating {
  excellent(5, '🌟', 'Excellent'),
  strong(4, '😊', 'Strong'),
  developing(3, '🙂', 'Developing'),
  needsFocus(2, '😐', 'Needs Focus'),
  requiresSupport(1, '🤝', 'Requires Support');

  const EmojiRating(this.value, this.emoji, this.label);

  final int value;
  final String emoji;
  final String label;
}

/// Lifecycle state of a faculty evaluation record.
enum EvaluationStatus {
  draft('Draft'),
  incomplete('Incomplete'),
  completed('Completed');

  const EvaluationStatus(this.label);

  final String label;
}

/// Outcome of the configurable Bronze / Silver / Gold classification engine.
///
/// Crucially, [incomplete] and [unconfigured] prevent premature or misleading
/// assignment of [bronze] before required criteria and approved rules exist.
enum PerformanceTier {
  gold('Gold'),
  silver('Silver'),
  bronze('Bronze'),
  belowThreshold('Below Threshold'),
  incomplete('Incomplete'),
  unconfigured('Policy Unconfigured');

  const PerformanceTier(this.label);

  final String label;
}
