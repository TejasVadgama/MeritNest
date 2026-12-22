import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/core/security/access_policy.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/app_user.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';
import 'package:meritnest/domain/models/fee_record.dart';
import 'package:meritnest/domain/models/homework_item.dart';
import 'package:meritnest/domain/models/student_profile.dart';

void main() {
  const admin = AppUser(
    id: 'u-admin',
    displayName: 'Admin User',
    email: 'admin@test.invalid',
    role: UserRole.adminHod,
  );
  const teacher = AppUser(
    id: 'u-teacher',
    displayName: 'Teacher User',
    email: 'teacher@test.invalid',
    role: UserRole.teacherFaculty,
    authorizedClassIds: {'class-a'},
  );
  const studentA = AppUser(
    id: 'u-student-a',
    displayName: 'Student A',
    email: 'studenta@test.invalid',
    role: UserRole.student,
    selfStudentId: 's-1',
  );
  const parentA = AppUser(
    id: 'u-parent-a',
    displayName: 'Parent A',
    email: 'parenta@test.invalid',
    role: UserRole.parent,
    linkedStudentIds: {'s-1'},
  );

  const profileA = StudentProfile(
    id: 's-1',
    fullName: 'Test Student A',
    enrollmentNumber: 'E-01',
    classId: 'class-a',
    className: 'Class A',
  );
  const profileB = StudentProfile(
    id: 's-2',
    fullName: 'Test Student B',
    enrollmentNumber: 'E-02',
    classId: 'class-b',
    className: 'Class B',
  );

  group('AccessPolicy', () {
    test('teachers only access authorized classes/students', () {
      expect(AccessPolicy.canViewStudent(teacher, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(teacher, profileB), isFalse);
      expect(AccessPolicy.canManageStudents(teacher), isFalse);
      expect(AccessPolicy.canConfigureClassificationPolicy(teacher), isFalse);
    });

    test('students only access their own records', () {
      expect(AccessPolicy.canViewStudent(studentA, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(studentA, profileB), isFalse);
    });

    test('parents only access linked child permitted records', () {
      expect(AccessPolicy.canViewStudent(parentA, profileA), isTrue);
      expect(AccessPolicy.canViewStudent(parentA, profileB), isFalse);

      final hiddenEval = FacultyEvaluation(
        id: 'e-1',
        studentId: 's-1',
        classId: 'class-a',
        evaluatorUserId: 'u-teacher',
        term: 'T1',
        createdAt: DateTime(2026),
        status: EvaluationStatus.completed,
        visibleToParent: false,
      );
      expect(AccessPolicy.canViewEvaluation(parentA, hiddenEval), isFalse);
      expect(AccessPolicy.canViewEvaluation(studentA, hiddenEval), isTrue);
    });

    test('teachers cannot view or manage fee records', () {
      final fee = FeeRecord(
        id: 'f-1',
        studentId: 's-1',
        title: 'Term Fee',
        amountDue: 1000,
        amountPaid: 500,
        dueDate: DateTime(2026),
        status: FeeStatus.partial,
      );
      expect(AccessPolicy.canViewFeeRecord(admin, fee), isTrue);
      expect(AccessPolicy.canViewFeeRecord(studentA, fee), isTrue);
      expect(AccessPolicy.canViewFeeRecord(parentA, fee), isTrue);
      expect(AccessPolicy.canViewFeeRecord(teacher, fee), isFalse);
    });

    test('repositories reject unauthorized mutations', () {
      final studentRepo = LocalStudentRepository();
      expect(
        () => studentRepo.add(teacher, profileA),
        throwsA(isA<AccessDeniedException>()),
      );
      studentRepo.add(admin, profileA);
      studentRepo.add(admin, profileB);

      expect(studentRepo.listVisibleTo(admin), hasLength(2));
      expect(studentRepo.listVisibleTo(teacher), [profileA]);
      expect(studentRepo.listVisibleTo(studentA), [profileA]);
      expect(studentRepo.listVisibleTo(parentA), [profileA]);
    });

    test('homework and announcements are scoped by class for students and parents', () {
      final hwRepo = LocalHomeworkRepository();
      final hwA = HomeworkItem(
        id: 'hw-1',
        classId: 'class-a',
        subject: 'Math',
        title: 'Class A Sheet',
        description: 'Practice',
        dueDate: DateTime(2026, 12, 30),
        assignedByUserId: 'u-teacher',
        createdAt: DateTime(2026, 12, 23),
      );
      final hwB = HomeworkItem(
        id: 'hw-2',
        classId: 'class-b',
        subject: 'Science',
        title: 'Class B Sheet',
        description: 'Lab',
        dueDate: DateTime(2026, 12, 30),
        assignedByUserId: 'u-admin',
        createdAt: DateTime(2026, 12, 23),
      );
      hwRepo.addItem(admin, hwA);
      hwRepo.addItem(admin, hwB);

      expect(hwRepo.listItemsVisibleTo(studentA, userClassIds: {'class-a'}), [hwA]);
      expect(hwRepo.listItemsVisibleTo(parentA, userClassIds: const {}), isEmpty);

      final annRepo = LocalAnnouncementRepository();
      final annClassA = Announcement(
        id: 'ann-1',
        title: 'Class A Update',
        body: 'Bring workbook',
        authorUserId: 'u-teacher',
        createdAt: DateTime(2026, 12, 23),
        targetClassIds: const {'class-a'},
      );
      annRepo.publish(admin, annClassA);

      expect(annRepo.listVisibleTo(studentA, userClassIds: {'class-a'}), [annClassA]);
      expect(annRepo.listVisibleTo(studentA, userClassIds: {'class-b'}), isEmpty);
      expect(
        AccessPolicy.canViewResult(
          studentA,
          AcademicResult(
            id: 'r-1',
            studentId: 's-2',
            classId: 'class-b',
            term: 'T1',
            subject: 'Math',
            marksObtained: 80,
            maxMarks: 100,
            recordedByUserId: 'u-admin',
            recordedAt: DateTime(2026),
          ),
        ),
        isFalse,
      );
    });
  });
}
