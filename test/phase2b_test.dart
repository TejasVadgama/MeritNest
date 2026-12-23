import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/classification_config.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';

void main() {
  group('Phase 2B — Faculty Evaluation & Privacy Rules', () {
    test('draft evaluations are hidden from students and parents', () {
      final controller = AppController()..loadDemoPreviewData();

      final adminViews =
          controller.evaluationRepository.listVisibleTo(LocalDemoData.demoAdmin);
      final teacherViews = controller.evaluationRepository
          .listVisibleTo(LocalDemoData.demoTeacher);
      final studentViews = controller.evaluationRepository
          .listVisibleTo(LocalDemoData.demoStudent);
      final parentViews = controller.evaluationRepository
          .listVisibleTo(LocalDemoData.demoParent);

      // Demo dataset has 1 released evaluation + 1 draft evaluation
      expect(adminViews, hasLength(2));
      expect(teacherViews, hasLength(2));
      expect(studentViews, hasLength(1));
      expect(studentViews.single.isReleased, isTrue);
      expect(parentViews, hasLength(1));
      expect(parentViews.single.isReleased, isTrue);
    });

    test('teachers may only evaluate assigned students; students cannot modify',
        () {
      final controller = AppController()..loadDemoPreviewData();
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);

      // Unassigned class cls-10b rejected
      expect(
        () => controller.saveEvaluation(
          evaluation: FacultyEvaluation(
            id: 'EV-UNAUTH',
            studentId: 'STU-DEMO-003',
            classId: 'cls-10b',
            evaluatorUserId: LocalDemoData.demoTeacher.id,
            term: 'Term 2',
            createdAt: DateTime(2026),
            status: EvaluationStatus.completed,
            criteriaScores: const {'c1': 80},
          ),
          isUpdate: false,
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Assigned class cls-10a allowed
      final saved = controller.saveEvaluation(
        evaluation: FacultyEvaluation(
          id: 'EV-AUTH',
          studentId: 'STU-DEMO-001',
          classId: 'cls-10a',
          evaluatorUserId: LocalDemoData.demoTeacher.id,
          term: 'Term 2',
          createdAt: DateTime(2026),
          status: EvaluationStatus.completed,
          criteriaScores: const {'c1': 88},
        ),
        isUpdate: false,
      );
      expect(saved.recordedTier, PerformanceTier.unconfigured);

      // Student cannot submit/modify official evaluations
      controller.authRepository.signInLocalSession(LocalDemoData.demoStudent);
      expect(
        () => controller.saveEvaluation(
          evaluation: saved.copyWith(id: 'EV-STUDENT-EDIT'),
          isUpdate: false,
        ),
        throwsA(isA<AccessDeniedException>()),
      );
    });

    test('incomplete evaluations never receive Bronze; unapproved stays unconfigured',
        () {
      final controller = AppController()..loadDemoPreviewData();
      controller.authRepository.signInLocalSession(LocalDemoData.demoAdmin);

      controller.updateClassificationConfig(
        const ClassificationConfig(
          policyName: 'Approved Rubric',
          isApproved: true,
          criteria: [
            EvaluationCriterion(id: 'exam', name: 'Exam', weight: 0.7),
            EvaluationCriterion(id: 'lab', name: 'Lab', weight: 0.3),
          ],
          requiredCriteriaIds: {'exam', 'lab'},
          goldMinScore: 85,
          silverMinScore: 70,
          bronzeMinScore: 50,
        ),
      );

      // Missing required criterion -> incomplete, NEVER Bronze
      final incomplete = controller.saveEvaluation(
        evaluation: FacultyEvaluation(
          id: 'EV-INC',
          studentId: 'STU-DEMO-001',
          classId: 'cls-10a',
          evaluatorUserId: LocalDemoData.demoAdmin.id,
          term: 'Term 2',
          createdAt: DateTime(2026),
          status: EvaluationStatus.completed,
          criteriaScores: const {'exam': 95},
        ),
        isUpdate: false,
      );
      expect(incomplete.status, EvaluationStatus.incomplete);
      expect(incomplete.recordedTier, PerformanceTier.incomplete);

      // Complete weighted evaluation: 90 * 0.7 + 60 * 0.3 = 63 + 18 = 81 -> Silver
      final complete = controller.saveEvaluation(
        evaluation: FacultyEvaluation(
          id: 'EV-COMP',
          studentId: 'STU-DEMO-001',
          classId: 'cls-10a',
          evaluatorUserId: LocalDemoData.demoAdmin.id,
          term: 'Term 2',
          createdAt: DateTime(2026),
          status: EvaluationStatus.completed,
          criteriaScores: const {'exam': 90, 'lab': 60},
          emojiFeedback: EmojiRating.strong,
        ),
        isUpdate: false,
      );
      expect(complete.status, EvaluationStatus.completed);
      expect(complete.recordedWeightedScore, closeTo(81.0, 0.001));
      expect(complete.recordedTier, PerformanceTier.silver);
      expect(complete.appliedPolicyVersion, 1);

      // Updating policy to v2 does NOT silently recalculate v1 snapshot
      controller.updateClassificationConfig(
        controller.evaluationRepository.config.copyWith(goldMinScore: 75),
      );
      final stored = controller.evaluationRepository
          .listVisibleTo(LocalDemoData.demoAdmin)
          .firstWhere((e) => e.id == 'EV-COMP');
      expect(stored.recordedTier, PerformanceTier.silver);
      expect(stored.appliedPolicyVersion, 1);
    });

    test('rejects invalid out-of-range normalized scores', () {
      final repo = LocalEvaluationRepository();
      expect(
        () => repo.add(
          LocalDemoData.demoAdmin,
          FacultyEvaluation(
            id: 'EV-BAD',
            studentId: 'STU-DEMO-001',
            classId: 'cls-10a',
            evaluatorUserId: LocalDemoData.demoAdmin.id,
            term: 'Term 1',
            createdAt: DateTime(2026),
            status: EvaluationStatus.completed,
            criteriaScores: const {'exam': 120},
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('Phase 2B — Widget Flows', () {
    testWidgets('Student sees released evaluation only on Progress & Dashboard',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.student,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      // Scroll dashboard to Latest Released Evaluation
      await tester.scrollUntilVisible(
        find.text('Latest Released Evaluation'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Latest Released Evaluation'), findsOneWidget);
      expect(find.textContaining('Draft note'), findsNothing);

      // Navigate to Progress tab
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();

      expect(find.text('Performance History'), findsWidgets);
      expect(find.text('Term 1 (DEMO)'), findsOneWidget);
      expect(find.text('Mid-Term (DEMO Draft)'), findsNothing);
      expect(find.text('Strong'), findsOneWidget);
    });

    testWidgets('Teacher can open Evaluation Form and validate missing term',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.teacherFaculty,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Evaluate'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Evaluation'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Submit'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Assessment period / term is required.'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Assessment period / term is required.'),
        findsOneWidget,
      );
    });
  });
}
