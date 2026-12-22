import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/core/evaluation/classification_engine.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/models/classification_config.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';

void main() {
  const engine = ClassificationEngine();

  final approvedConfig = ClassificationConfig(
    isApproved: true,
    approvedByUserId: 'u-admin',
    approvedAt: DateTime(2026),
    requiredCriteriaIds: const {'attendance', 'assignments'},
    goldMinScore: 85,
    silverMinScore: 70,
    bronzeMinScore: 50,
  );

  FacultyEvaluation makeEval({
    EvaluationStatus status = EvaluationStatus.completed,
    Map<String, double> scores = const {'attendance': 90, 'assignments': 80},
  }) {
    return FacultyEvaluation(
      id: 'eval-1',
      studentId: 's-1',
      classId: 'c-1',
      evaluatorUserId: 't-1',
      term: 'Term 1',
      createdAt: DateTime(2026),
      status: status,
      criteriaScores: scores,
    );
  }

  group('ClassificationEngine', () {
    test('incomplete evaluation never receives Bronze', () {
      final result = engine.classify(
        evaluation: makeEval(status: EvaluationStatus.incomplete),
        config: approvedConfig,
      );
      expect(result.tier, PerformanceTier.incomplete);
    });

    test('missing required criteria returns incomplete, never Bronze', () {
      final result = engine.classify(
        evaluation: makeEval(scores: const {'attendance': 95}),
        config: approvedConfig,
      );
      expect(result.tier, PerformanceTier.incomplete);
      expect(result.missingCriteriaIds, contains('assignments'));
    });

    test('unapproved policy returns unconfigured instead of guessing thresholds', () {
      final result = engine.classify(
        evaluation: makeEval(),
        config: const ClassificationConfig(),
      );
      expect(result.tier, PerformanceTier.unconfigured);
    });

    test('approved thresholds classify gold, silver, bronze, and belowThreshold', () {
      expect(
        engine
            .classify(
              evaluation: makeEval(scores: const {'attendance': 90, 'assignments': 86}),
              config: approvedConfig,
            )
            .tier,
        PerformanceTier.gold,
      );
      expect(
        engine
            .classify(
              evaluation: makeEval(scores: const {'attendance': 75, 'assignments': 75}),
              config: approvedConfig,
            )
            .tier,
        PerformanceTier.silver,
      );
      expect(
        engine
            .classify(
              evaluation: makeEval(scores: const {'attendance': 55, 'assignments': 55}),
              config: approvedConfig,
            )
            .tier,
        PerformanceTier.bronze,
      );
      expect(
        engine
            .classify(
              evaluation: makeEval(scores: const {'attendance': 40, 'assignments': 40}),
              config: approvedConfig,
            )
            .tier,
        PerformanceTier.belowThreshold,
      );
    });

    test('applies configured criteria weights accurately', () {
      final weightedConfig = ClassificationConfig(
        isApproved: true,
        requiredCriteriaIds: const {'exam', 'participation'},
        criteriaWeights: const {'exam': 0.8, 'participation': 0.2},
        goldMinScore: 85,
        silverMinScore: 70,
        bronzeMinScore: 50,
      );
      final result = engine.classify(
        evaluation: makeEval(
          scores: const {'exam': 90, 'participation': 60},
        ),
        config: weightedConfig,
      );
      // 90 * 0.8 + 60 * 0.2 = 72 + 12 = 84 -> Silver (not equal-weight 75)
      expect(result.weightedScore, closeTo(84.0, 0.001));
      expect(result.tier, PerformanceTier.silver);
    });
  });
}
