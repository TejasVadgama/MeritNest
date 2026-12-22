import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/core/evaluation/classification_engine.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/classification_config.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';
import 'package:meritnest/domain/models/student_profile.dart';

void main() {
  group('Phase 2A — Student Management Repository', () {
    test('supports create, edit, class assignment, and deactivation', () {
      final repo = LocalStudentRepository();
      const admin = LocalDemoData.demoAdmin;

      const created = StudentProfile(
        id: 'STU-100',
        fullName: 'Alpha Student',
        enrollmentNumber: 'R-100',
        classId: 'cls-10a',
        className: 'Grade 10',
        section: 'A',
        guardianRelationship: 'Parent',
      );
      repo.add(admin, created);
      expect(repo.listVisibleTo(admin), hasLength(1));

      final edited = created.copyWith(
        fullName: 'Alpha Updated',
        classId: 'cls-10b',
        className: 'Grade 10',
        section: 'B',
      );
      repo.update(admin, edited);
      expect(repo.findById(admin, 'STU-100')!.fullName, 'Alpha Updated');
      expect(repo.findById(admin, 'STU-100')!.classId, 'cls-10b');

      repo.setActiveStatus(admin, 'STU-100', isActive: false);
      expect(repo.findById(admin, 'STU-100')!.isActive, isFalse);
      expect(repo.listVisibleTo(admin, includeInactive: false), isEmpty);
      expect(repo.listVisibleTo(admin, includeInactive: true), hasLength(1));
    });

    test('validates required fields and prevents duplicate IDs or roll numbers',
        () {
      final repo = LocalStudentRepository();
      const admin = LocalDemoData.demoAdmin;

      expect(
        () => repo.add(
          admin,
          const StudentProfile(
            id: '',
            fullName: 'Missing ID',
            enrollmentNumber: 'R-1',
            classId: 'cls-10a',
            className: 'Grade 10',
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      const s1 = StudentProfile(
        id: 'STU-1',
        fullName: 'One',
        enrollmentNumber: 'R-1',
        classId: 'cls-10a',
        className: 'Grade 10',
      );
      repo.add(admin, s1);

      expect(
        () => repo.add(admin, s1.copyWith(enrollmentNumber: 'R-2')),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.add(admin, s1.copyWith(id: 'STU-2')),
        throwsA(isA<ValidationException>()),
      );
    });

    test('enforces role-based access across demo preview users', () {
      final controller = AppController()..loadDemoPreviewData();
      final repo = controller.studentRepository;

      expect(repo.listVisibleTo(LocalDemoData.demoAdmin), hasLength(4));
      expect(
        repo
            .listVisibleTo(LocalDemoData.demoTeacher)
            .every((s) => s.classId == 'cls-10a'),
        isTrue,
      );
      expect(repo.listVisibleTo(LocalDemoData.demoTeacher), hasLength(2));
      expect(
        repo.listVisibleTo(LocalDemoData.demoStudent).map((s) => s.id),
        ['STU-DEMO-001'],
      );
      expect(
        repo.listVisibleTo(LocalDemoData.demoParent).map((s) => s.id),
        ['STU-DEMO-001'],
      );

      expect(
        () => repo.setActiveStatus(
          LocalDemoData.demoTeacher,
          'STU-DEMO-001',
          isActive: false,
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Cross-module RBAC counts on synthetic DEMO dataset
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(3),
      );
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoTeacher),
        hasLength(2),
      );
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoStudent),
        hasLength(1),
      );
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(2),
      );
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoTeacher),
        isEmpty,
      );
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoParent),
        hasLength(1),
      );
    });
  });

  group('Phase 2A — Classification Policy Editor & Rules', () {
    test('rejects invalid thresholds, inconsistent weights, and unauthorized edits',
        () {
      final repo = LocalEvaluationRepository();
      const admin = LocalDemoData.demoAdmin;
      const teacher = LocalDemoData.demoTeacher;

      const criterion = EvaluationCriterion(
        id: 'c1',
        name: 'Participation',
        maxScore: 100,
      );

      // Invalid threshold order: Gold < Silver
      const badOrder = ClassificationConfig(
        policyName: 'Bad Order',
        isApproved: true,
        criteria: [criterion],
        goldMinScore: 60,
        silverMinScore: 75,
        bronzeMinScore: 50,
      );
      expect(badOrder.validate(), isNotEmpty);
      expect(
        () => repo.updateConfig(admin, badOrder),
        throwsA(isA<ValidationException>()),
      );

      // Partial weights across criteria
      const badWeights = ClassificationConfig(
        policyName: 'Bad Weights',
        isApproved: false,
        criteria: [
          EvaluationCriterion(id: 'c1', name: 'A', weight: 0.7),
          EvaluationCriterion(id: 'c2', name: 'B'),
        ],
      );
      expect(badWeights.validate(), isNotEmpty);

      // Non-admin cannot modify policy
      expect(
        () => repo.updateConfig(teacher, const ClassificationConfig()),
        throwsA(isA<AccessDeniedException>()),
      );
    });

    test('tracks policy versions without silently recalculating old evaluations',
        () {
      final repo = LocalEvaluationRepository();
      const admin = LocalDemoData.demoAdmin;
      const engine = ClassificationEngine();

      // Default initial policy is unconfigured
      expect(repo.config.isReadyForClassification, isFalse);

      const v1 = ClassificationConfig(
        policyName: 'Term 1 Policy',
        isApproved: true,
        criteria: [
          EvaluationCriterion(id: 'c1', name: 'Core', maxScore: 100),
        ],
        requiredCriteriaIds: {'c1'},
        goldMinScore: 80,
        silverMinScore: 65,
        bronzeMinScore: 50,
      );
      repo.updateConfig(admin, v1);
      expect(repo.config.policyVersion, 1);

      final historicalEval = FacultyEvaluation(
        id: 'ev-1',
        studentId: 'STU-DEMO-001',
        classId: 'cls-10a',
        evaluatorUserId: 'demo-teacher-01',
        term: 'T1',
        createdAt: DateTime(2026),
        status: EvaluationStatus.completed,
        criteriaScores: const {'c1': 82},
        appliedPolicyVersion: repo.config.policyVersion,
        recordedTier: engine
            .classify(
              evaluation: FacultyEvaluation(
                id: 'ev-1',
                studentId: 'STU-DEMO-001',
                classId: 'cls-10a',
                evaluatorUserId: 'demo-teacher-01',
                term: 'T1',
                createdAt: DateTime(2026),
                status: EvaluationStatus.completed,
                criteriaScores: const {'c1': 82},
              ),
              config: repo.config,
            )
            .tier,
      );
      repo.add(admin, historicalEval);
      expect(historicalEval.recordedTier, PerformanceTier.gold);

      // Update policy to v2 with stricter Gold threshold (95)
      repo.updateConfig(admin, v1.copyWith(goldMinScore: 95));
      expect(repo.config.policyVersion, 2);
      expect(repo.policyHistory, hasLength(2));

      // Historical evaluation snapshot remains untouched (Gold, v1)
      final stored = repo.listVisibleTo(admin).single;
      expect(stored.appliedPolicyVersion, 1);
      expect(stored.recordedTier, PerformanceTier.gold);
    });
  });

  group('Phase 2A — Widget Flows', () {
    testWidgets('Admin can add student via form and search the directory',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.adminHod,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Students'));
      await tester.pumpAndSettle();

      expect(find.text('Demo Student 01'), findsOneWidget);

      await tester.tap(find.text('Add Student'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Student ID *'),
        'STU-TEST-09',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name *'),
        'Test Learner',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Roll Number *'),
        'ROLL-09',
      );
      await tester.scrollUntilVisible(
        find.text('Create Student'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Create Student'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'ROLL-09',
      );
      await tester.pumpAndSettle();
      expect(find.text('Test Learner'), findsOneWidget);
      expect(find.text('Demo Student 01'), findsNothing);
    });

    testWidgets('Admin can open Classification Policy Editor and see validation',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(role: UserRole.adminHod);
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Evaluate'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Classification Policy Editor'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Gold'),
        '60',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Silver'),
        '80',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bronze'),
        '50',
      );

      await tester.scrollUntilVisible(
        find.text('Save Policy Version'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Policy Version'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Gold threshold must be greater than or equal to Silver'),
        findsOneWidget,
      );
    });
  });
}
