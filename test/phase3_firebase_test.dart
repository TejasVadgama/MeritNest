import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/backend_config.dart';
import 'package:meritnest/data/firebase/fcm_notification_service.dart';
import 'package:meritnest/data/firebase/firebase_bootstrap.dart';
import 'package:meritnest/data/firebase/firestore_mappers.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/app_user.dart';
import 'package:meritnest/domain/models/attendance_record.dart';
import 'package:meritnest/domain/models/classification_config.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';
import 'package:meritnest/domain/models/fee_record.dart';
import 'package:meritnest/domain/models/homework_item.dart';
import 'package:meritnest/domain/models/student_profile.dart';

void main() {
  group('Phase 3 — Firebase Bootstrap & Configuration Safeguards', () {
    test('configures real project and falls back gracefully on host VM', () async {
      expect(BackendConfig.isFirebaseConfigured, isTrue);
      expect(BackendConfig.projectId, 'meritnest-77d0b');
      final initialized = await FirebaseBootstrap.initializeIfConfigured();
      expect(initialized, isFalse);
      expect(FirebaseBootstrap.isInitialized, isFalse);
    });

    test('local mode remains fully operational alongside Firebase layer', () async {
      final controller = AppController();
      expect(controller.isFirebaseConfigured, isTrue);
      await controller.enterLocalWorkspace(
        role: UserRole.adminHod,
        loadDemoRecords: true,
      );
      expect(controller.isAuthenticated, isTrue);
      expect(
        controller.studentRepository.listVisibleTo(controller.currentUser!),
        hasLength(4),
      );
    });
  });

  group('Phase 3 — Firestore Mappers Round-Trip Serialization', () {
    test('serializes and restores AppUser with role & authorization scopes', () {
      const user = AppUser(
        id: 'uid-1',
        displayName: 'Faculty One',
        email: 'faculty@school.invalid',
        role: UserRole.teacherFaculty,
        authorizedClassIds: {'cls-10a', 'cls-10b'},
        authorizedStudentIds: {'s-1'},
      );
      final restored = FirestoreMappers.userFromMap(
        user.id,
        FirestoreMappers.userToMap(user),
      );
      expect(restored.id, user.id);
      expect(restored.role, UserRole.teacherFaculty);
      expect(restored.authorizedClassIds, {'cls-10a', 'cls-10b'});
      expect(restored.authorizedStudentIds, {'s-1'});
    });

    test('serializes unknown user role safely to least-privilege student', () {
      final restored = FirestoreMappers.userFromMap('u-x', {
        'displayName': 'Unknown',
        'email': 'x@test.invalid',
        'role': 'superOwner',
      });
      expect(restored.role, UserRole.student);
    });

    test('round-trips Student, Attendance, Homework, Submission, Result, Fee', () {
      const student = StudentProfile(
        id: 's-1',
        fullName: 'Learner',
        enrollmentNumber: 'R-01',
        classId: 'cls-10a',
        className: 'Grade 10',
        section: 'A',
        guardianName: 'Parent',
        guardianRelationship: 'Mother',
        guardianIds: {'p-1'},
      );
      final sBack = FirestoreMappers.studentFromMap(
        student.id,
        FirestoreMappers.studentToMap(student),
      );
      expect(sBack.enrollmentNumber, 'R-01');
      expect(sBack.guardianIds, {'p-1'});

      final att = AttendanceRecord(
        id: 'a-1',
        studentId: 's-1',
        classId: 'cls-10a',
        date: DateTime.utc(2026, 12, 23),
        status: AttendanceStatus.late,
        markedByUserId: 't-1',
        subject: 'Math',
      );
      final aBack = FirestoreMappers.attendanceFromMap(
        att.id,
        FirestoreMappers.attendanceToMap(att),
      );
      expect(aBack.status, AttendanceStatus.late);
      expect(aBack.duplicateKey, att.duplicateKey);

      final hw = HomeworkItem(
        id: 'h-1',
        classId: 'cls-10a',
        subject: 'Math',
        title: 'Sheet 1',
        description: 'Desc',
        instructions: 'Steps',
        dueDate: DateTime.utc(2026, 12, 30),
        assignedByUserId: 't-1',
        createdAt: DateTime.utc(2026, 12, 23),
        isPublished: false,
      );
      final hBack = FirestoreMappers.homeworkFromMap(
        hw.id,
        FirestoreMappers.homeworkToMap(hw),
      );
      expect(hBack.isPublished, isFalse);
      expect(hBack.instructions, 'Steps');

      final sub = HomeworkSubmission(
        id: 'sub-1',
        homeworkId: 'h-1',
        studentId: 's-1',
        status: HomeworkStatus.reviewed,
        submissionText: 'Answer',
        submittedAt: DateTime.utc(2026, 12, 24),
        feedback: 'Well done',
      );
      final subBack = FirestoreMappers.submissionFromMap(
        sub.id,
        FirestoreMappers.submissionToMap(sub),
      );
      expect(subBack.status, HomeworkStatus.reviewed);
      expect(subBack.feedback, 'Well done');

      final res = AcademicResult(
        id: 'r-1',
        studentId: 's-1',
        classId: 'cls-10a',
        term: 'Term 1',
        subject: 'Math',
        marksObtained: 88,
        maxMarks: 100,
        recordedByUserId: 't-1',
        recordedAt: DateTime.utc(2026, 12, 20),
      );
      final rBack = FirestoreMappers.resultFromMap(
        res.id,
        FirestoreMappers.resultToMap(res),
      );
      expect(rBack.percentage, closeTo(88.0, 0.001));

      final fee = FeeRecord(
        id: 'f-1',
        studentId: 's-1',
        title: 'Tuition',
        amountDue: 1000,
        amountPaid: 400,
        dueDate: DateTime.utc(2026, 12, 31),
        status: FeeStatus.partial,
      );
      final fBack = FirestoreMappers.feeFromMap(
        fee.id,
        FirestoreMappers.feeToMap(fee),
      );
      expect(fBack.balance, 600);
      expect(fBack.status, FeeStatus.partial);
    });

    test('round-trips Evaluation, ClassificationConfig, and Announcement', () {
      final ev = FacultyEvaluation(
        id: 'e-1',
        studentId: 's-1',
        classId: 'cls-10a',
        evaluatorUserId: 't-1',
        term: 'Term 1',
        createdAt: DateTime.utc(2026, 12, 20),
        status: EvaluationStatus.completed,
        criteriaScores: const {'c1': 85},
        criteriaLabels: const {'c1': 'Participation'},
        emojiFeedback: EmojiRating.strong,
        appliedPolicyVersion: 2,
        recordedTier: PerformanceTier.silver,
        recordedWeightedScore: 85.0,
      );
      final eBack = FirestoreMappers.evaluationFromMap(
        ev.id,
        FirestoreMappers.evaluationToMap(ev),
      );
      expect(eBack.emojiFeedback, EmojiRating.strong);
      expect(eBack.recordedTier, PerformanceTier.silver);
      expect(eBack.appliedPolicyVersion, 2);

      const cfg = ClassificationConfig(
        policyVersion: 2,
        policyName: 'Policy v2',
        isApproved: true,
        criteria: [
          EvaluationCriterion(id: 'c1', name: 'Participation', weight: 1.0),
        ],
        requiredCriteriaIds: {'c1'},
        goldMinScore: 90,
        silverMinScore: 75,
        bronzeMinScore: 55,
      );
      final cfgBack = FirestoreMappers.classificationConfigFromMap(
        FirestoreMappers.classificationConfigToMap(cfg),
      );
      expect(cfgBack.isApproved, isTrue);
      expect(cfgBack.criteria.single.name, 'Participation');
      expect(cfgBack.goldMinScore, 90);

      final ann = Announcement(
        id: 'ann-1',
        title: 'Notice',
        body: 'Body',
        authorUserId: 'a-1',
        createdAt: DateTime.utc(2026, 12, 23),
        targetRoles: const {UserRole.student, UserRole.parent},
        targetClassIds: const {'cls-10a'},
        isPublished: false,
        isArchived: true,
      );
      final annBack = FirestoreMappers.announcementFromMap(
        ann.id,
        FirestoreMappers.announcementToMap(ann),
      );
      expect(annBack.targetRoles, {UserRole.student, UserRole.parent});
      expect(annBack.isPublished, isFalse);
      expect(annBack.isArchived, isTrue);
    });
  });

  group('Phase 3 — FCM Payload Routing & Topics', () {
    test('routes notification categories to expected app modules', () {
      expect(
        NotificationPayload.fromMap(data: {'type': 'announcement'})
            .targetModuleKey,
        'announcements',
      );
      expect(
        NotificationPayload.fromMap(data: {'type': 'homework_published'})
            .targetModuleKey,
        'homework',
      );
      expect(
        NotificationPayload.fromMap(data: {'type': 'homework_feedback'})
            .targetModuleKey,
        'homework',
      );
      expect(
        NotificationPayload.fromMap(data: {'type': 'result_published'})
            .targetModuleKey,
        'results',
      );
      expect(
        NotificationPayload.fromMap(data: {'type': 'unknown'}).category,
        NotificationCategory.institutionalUpdate,
      );
    });

    test('computes deterministic role & class topics', () {
      final topics = FcmNotificationService.topicsForUser(
        LocalDemoData.demoTeacher,
        classIds: LocalDemoData.demoTeacher.authorizedClassIds,
      );
      expect(topics, contains('campus_all'));
      expect(topics, contains('role_teacherFaculty'));
      expect(topics, contains('class_cls-10a'));
    });
  });
}
