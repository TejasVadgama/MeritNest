import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/core/security/access_policy.dart';
import 'package:meritnest/data/firebase/firestore_mappers.dart';
import 'package:meritnest/data/sync/sync_engine.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/app_user.dart';
import 'package:meritnest/domain/models/attendance_record.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';
import 'package:meritnest/domain/models/fee_record.dart';
import 'package:meritnest/domain/models/homework_item.dart';
import 'package:meritnest/domain/models/student_profile.dart';

void main() {
  final admin = const AppUser(
    id: 'uid-admin',
    displayName: 'Principal HOD',
    email: 'admin@example.edu',
    role: UserRole.adminHod,
  );
  final teacherA = const AppUser(
    id: 'uid-teacher-a',
    displayName: 'Faculty A',
    email: 'teacher.a@example.edu',
    role: UserRole.teacherFaculty,
    authorizedClassIds: {'cls-a'},
  );
  final studentA = const AppUser(
    id: 'uid-student-a',
    displayName: 'Student A',
    email: 'student.a@example.edu',
    role: UserRole.student,
    selfStudentId: 'stu-a',
    linkedClassIds: {'cls-a'},
  );
  final parentA = const AppUser(
    id: 'uid-parent-a',
    displayName: 'Parent A',
    email: 'parent.a@example.edu',
    role: UserRole.parent,
    linkedStudentIds: {'stu-a'},
    linkedClassIds: {'cls-a'},
  );

  final profileA = const StudentProfile(
    id: 'stu-a',
    fullName: 'Student A',
    enrollmentNumber: 'ENR-A',
    classId: 'cls-a',
    className: 'Class A',
    section: 'A',
    guardianIds: {'uid-parent-a'},
  );
  final profileB = const StudentProfile(
    id: 'stu-b',
    fullName: 'Student B',
    enrollmentNumber: 'ENR-B',
    classId: 'cls-b',
    className: 'Class B',
    section: 'B',
  );

  group('Final Four-Role Contract & Field Whitelist', () {
    test('UserRole internal names match firestore.rules exactly', () {
      expect(UserRole.adminHod.name, 'adminHod');
      expect(UserRole.teacherFaculty.name, 'teacherFaculty');
      expect(UserRole.student.name, 'student');
      expect(UserRole.parent.name, 'parent');
    });

    test('AppUser serializes only the whitelisted users/{uid} fields', () {
      final map = FirestoreMappers.userToMap(studentA);
      expect(
        map.keys.toSet(),
        equals({
          'id',
          'displayName',
          'email',
          'role',
          'authorizedClassIds',
          'authorizedStudentIds',
          'linkedStudentIds',
          'linkedClassIds',
          'selfStudentId',
        }),
      );
      expect(map['role'], 'student');
      expect(map['selfStudentId'], 'stu-a');
      expect(map['linkedClassIds'], ['cls-a']);
    });

    test('AppUser round-trips all four roles cleanly', () {
      for (final user in [admin, teacherA, studentA, parentA]) {
        final decoded = FirestoreMappers.userFromMap(
          user.id,
          FirestoreMappers.userToMap(user),
        );
        expect(decoded.id, user.id);
        expect(decoded.role, user.role);
        expect(decoded.authorizedClassIds, user.authorizedClassIds);
        expect(decoded.authorizedStudentIds, user.authorizedStudentIds);
        expect(decoded.linkedStudentIds, user.linkedStudentIds);
        expect(decoded.linkedClassIds, user.linkedClassIds);
        expect(decoded.selfStudentId, user.selfStudentId);
      }
    });
  });

  group('Final Four-Role AccessPolicy Matrix', () {
    test('Student records enforce least-privilege across all four roles', () {
      expect(AccessPolicy.canViewStudent(admin, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(admin, profileB), isTrue);
      expect(AccessPolicy.canViewStudent(teacherA, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(teacherA, profileB), isFalse);
      expect(AccessPolicy.canViewStudent(studentA, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(studentA, profileB), isFalse);
      expect(AccessPolicy.canViewStudent(parentA, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(parentA, profileB), isFalse);

      expect(AccessPolicy.canManageStudents(admin), isTrue);
      expect(AccessPolicy.canManageStudents(teacherA), isFalse);
      expect(AccessPolicy.canManageStudents(studentA), isFalse);
      expect(AccessPolicy.canManageStudents(parentA), isFalse);
    });

    test('Attendance, Results, Homework & Submissions enforce class scope', () {
      final attA = AttendanceRecord(
        id: 'att-a',
        studentId: 'stu-a',
        classId: 'cls-a',
        date: DateTime(2026, 12, 1),
        status: AttendanceStatus.present,
        markedByUserId: teacherA.id,
      );
      final resA = AcademicResult(
        id: 'res-a',
        studentId: 'stu-a',
        classId: 'cls-a',
        term: 'Term 1',
        subject: 'Mathematics',
        marksObtained: 80,
        maxMarks: 100,
        recordedByUserId: teacherA.id,
        recordedAt: DateTime(2026, 12, 1),
      );
      final hwDraft = HomeworkItem(
        id: 'hw-draft',
        classId: 'cls-a',
        subject: 'Science',
        title: 'Draft HW',
        description: 'Unpublished',
        assignedByUserId: teacherA.id,
        dueDate: DateTime(2026, 12, 10),
        createdAt: DateTime(2026, 12, 1),
        isPublished: false,
      );
      final hwPub = HomeworkItem(
        id: 'hw-pub',
        classId: 'cls-a',
        subject: 'Science',
        title: 'Published HW',
        description: 'Visible to class A',
        assignedByUserId: teacherA.id,
        dueDate: DateTime(2026, 12, 10),
        createdAt: DateTime(2026, 12, 1),
        isPublished: true,
      );

      expect(AccessPolicy.canViewAttendance(teacherA, attA), isTrue);
      expect(AccessPolicy.canMarkAttendance(teacherA, classId: 'cls-b', studentId: 'stu-b'), isFalse);
      expect(AccessPolicy.canMarkAttendance(studentA, classId: 'cls-a', studentId: 'stu-a'), isFalse);
      expect(AccessPolicy.canMarkAttendance(parentA, classId: 'cls-a', studentId: 'stu-a'), isFalse);

      expect(AccessPolicy.canViewResult(studentA, resA), isTrue);
      expect(AccessPolicy.canManageResults(admin, classId: 'cls-b'), isTrue);
      expect(AccessPolicy.canManageResults(teacherA, classId: 'cls-a'), isTrue);
      expect(AccessPolicy.canManageResults(teacherA, classId: 'cls-b'), isFalse);
      expect(AccessPolicy.canManageResults(studentA, classId: 'cls-a'), isFalse);
      expect(AccessPolicy.canManageResults(parentA, classId: 'cls-a'), isFalse);

      expect(AccessPolicy.canViewHomework(studentA, hwDraft, userClassIds: {'cls-a'}), isFalse);
      expect(AccessPolicy.canViewHomework(parentA, hwDraft, userClassIds: {'cls-a'}), isFalse);
      expect(AccessPolicy.canViewHomework(studentA, hwPub, userClassIds: {'cls-a'}), isTrue);
      expect(AccessPolicy.canViewHomework(studentA, hwPub, userClassIds: {'cls-b'}), isFalse);

      expect(
        AccessPolicy.canSubmitHomework(
          studentA,
          studentId: 'stu-a',
          classId: 'cls-a',
          userClassIds: {'cls-a'},
        ),
        isTrue,
      );
      expect(
        AccessPolicy.canSubmitHomework(
          parentA,
          studentId: 'stu-a',
          classId: 'cls-a',
          userClassIds: {'cls-a'},
        ),
        isFalse,
      );
      expect(AccessPolicy.canReviewHomeworkSubmission(studentA, classId: 'cls-a'), isFalse);
      expect(AccessPolicy.canReviewHomeworkSubmission(parentA, classId: 'cls-a'), isFalse);
      expect(AccessPolicy.canReviewHomeworkSubmission(teacherA, classId: 'cls-a'), isTrue);
      expect(AccessPolicy.canReviewHomeworkSubmission(teacherA, classId: 'cls-b'), isFalse);
    });

    test('Fees deny teachers; Evaluations hide drafts & private parent items', () {
      final feeA = FeeRecord(
        id: 'fee-a',
        studentId: 'stu-a',
        title: 'Tuition Fee',
        term: 'Term 1',
        amountDue: 1000,
        amountPaid: 500,
        dueDate: DateTime(2026, 12, 15),
        status: FeeStatus.partial,
      );
      expect(AccessPolicy.canViewFeeRecord(admin, feeA), isTrue);
      expect(AccessPolicy.canViewFeeRecord(teacherA, feeA), isFalse);
      expect(AccessPolicy.canViewFeeRecord(studentA, feeA), isTrue);
      expect(AccessPolicy.canViewFeeRecord(parentA, feeA), isTrue);
      expect(AccessPolicy.canManageFees(admin), isTrue);
      expect(AccessPolicy.canManageFees(teacherA), isFalse);

      final draftEval = FacultyEvaluation(
        id: 'ev-draft',
        studentId: 'stu-a',
        classId: 'cls-a',
        evaluatorUserId: teacherA.id,
        term: 'Term 1',
        createdAt: DateTime(2026, 12, 1),
        status: EvaluationStatus.draft,
        appliedPolicyVersion: 1,
        recordedTier: PerformanceTier.incomplete,
        visibleToParent: true,
      );
      final releasedHiddenFromParent = FacultyEvaluation(
        id: 'ev-rel-noparent',
        studentId: 'stu-a',
        classId: 'cls-a',
        evaluatorUserId: teacherA.id,
        term: 'Term 1',
        createdAt: DateTime(2026, 12, 1),
        status: EvaluationStatus.completed,
        appliedPolicyVersion: 1,
        recordedTier: PerformanceTier.unconfigured,
        visibleToParent: false,
      );

      expect(AccessPolicy.canViewEvaluation(teacherA, draftEval), isTrue);
      expect(AccessPolicy.canViewEvaluation(studentA, draftEval), isFalse);
      expect(AccessPolicy.canViewEvaluation(parentA, draftEval), isFalse);
      expect(AccessPolicy.canViewEvaluation(studentA, releasedHiddenFromParent), isTrue);
      expect(AccessPolicy.canViewEvaluation(parentA, releasedHiddenFromParent), isFalse);

      expect(AccessPolicy.canConfigureClassificationPolicy(admin), isTrue);
      expect(AccessPolicy.canConfigureClassificationPolicy(teacherA), isFalse);
      expect(AccessPolicy.canConfigureClassificationPolicy(studentA), isFalse);
      expect(AccessPolicy.canConfigureClassificationPolicy(parentA), isFalse);

      // Teachers cannot impersonate or overwrite another evaluator's record.
      expect(
        AccessPolicy.canModifyEvaluation(
          teacherA,
          classId: 'cls-a',
          studentId: 'stu-a',
          evaluatorUserId: teacherA.id,
        ),
        isTrue,
      );
      expect(
        AccessPolicy.canModifyEvaluation(
          teacherA,
          classId: 'cls-a',
          studentId: 'stu-a',
          evaluatorUserId: 'uid-other-teacher',
        ),
        isFalse,
      );
      expect(
        AccessPolicy.canModifyEvaluation(
          teacherA,
          classId: 'cls-a',
          studentId: 'stu-a',
          evaluatorUserId: teacherA.id,
          existingEvaluatorUserId: 'uid-other-teacher',
        ),
        isFalse,
      );
      expect(
        AccessPolicy.canModifyEvaluation(
          admin,
          classId: 'cls-a',
          studentId: 'stu-a',
          evaluatorUserId: teacherA.id,
          existingEvaluatorUserId: 'uid-other-teacher',
        ),
        isTrue,
      );
    });

    test('Announcements enforce role + class targeting and admin-only management', () {
      final clsANotice = Announcement(
        id: 'ann-a',
        title: 'Class A Notice',
        body: 'Only for students/parents of cls-a',
        authorUserId: admin.id,
        createdAt: DateTime(2026, 12, 1),
        isPublished: true,
        isArchived: false,
        targetRoles: const {UserRole.student, UserRole.parent},
        targetClassIds: const {'cls-a'},
      );
      expect(AccessPolicy.canViewAnnouncement(admin, clsANotice), isTrue);
      expect(AccessPolicy.canViewAnnouncement(teacherA, clsANotice, userClassIds: {'cls-a'}), isFalse);
      expect(AccessPolicy.canViewAnnouncement(studentA, clsANotice, userClassIds: {'cls-a'}), isTrue);
      expect(AccessPolicy.canViewAnnouncement(studentA, clsANotice, userClassIds: {'cls-b'}), isFalse);
      expect(AccessPolicy.canViewAnnouncement(parentA, clsANotice, userClassIds: {'cls-a'}), isTrue);

      expect(AccessPolicy.canManageAnnouncements(admin), isTrue);
      expect(AccessPolicy.canManageAnnouncements(teacherA), isFalse);
      expect(AccessPolicy.canManageAnnouncements(studentA), isFalse);
      expect(AccessPolicy.canManageAnnouncements(parentA), isFalse);
    });
  });

  group('SyncEngine Conflict Resolution', () {
    test('Newer cloud record wins; equal or older cloud keeps local', () {
      final t1 = DateTime.utc(2026, 12, 1, 10, 0);
      final t2 = DateTime.utc(2026, 12, 1, 11, 0);
      expect(
        SyncEngine.resolveConflict(localUpdatedAt: t1, cloudUpdatedAt: t2),
        MergeDecision.applyCloud,
      );
      expect(
        SyncEngine.resolveConflict(localUpdatedAt: t2, cloudUpdatedAt: t1),
        MergeDecision.keepLocal,
      );
      expect(
        SyncEngine.resolveConflict(localUpdatedAt: t2, cloudUpdatedAt: t2),
        MergeDecision.keepLocal,
      );
    });
  });
}
