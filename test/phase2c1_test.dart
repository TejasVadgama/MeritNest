import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/attendance_record.dart';
import 'package:meritnest/domain/models/homework_item.dart';

void main() {
  group('Phase 2C1 — Attendance Management', () {
    test('prevents duplicates and unauthorized modifications', () {
      final controller = AppController()..loadDemoPreviewData();
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);

      final entry = AttendanceRecord(
        id: 'ATT-NEW-1',
        studentId: 'STU-DEMO-001',
        classId: 'cls-10a',
        date: DateTime(2026, 12, 22),
        status: AttendanceStatus.absent,
        markedByUserId: LocalDemoData.demoTeacher.id,
        subject: 'CPMAD',
      );
      // Duplicate of ATT-DEMO-01 (same student, class, date, subject)
      expect(
        () => controller.recordAttendance(entry),
        throwsA(isA<ValidationException>()),
      );

      // Different date allowed
      final nextDay = entry.copyWith(
        id: 'ATT-NEW-2',
        date: DateTime(2026, 12, 23),
      );
      controller.recordAttendance(nextDay);
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoTeacher),
        hasLength(3),
      );

      // Edit allowed for assigned class
      controller.updateAttendance(
        nextDay.copyWith(status: AttendanceStatus.late, remarks: 'Traffic'),
      );
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoTeacher)
            .first
            .status,
        AttendanceStatus.late,
      );

      // Unassigned class rejected
      expect(
        () => controller.recordAttendance(
          entry.copyWith(
            id: 'ATT-UNAUTH',
            studentId: 'STU-DEMO-003',
            classId: 'cls-10b',
            date: DateTime(2026, 12, 24),
          ),
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Student cannot mark attendance
      controller.authRepository.signInLocalSession(LocalDemoData.demoStudent);
      expect(
        () => controller.recordAttendance(
          entry.copyWith(id: 'ATT-STU', date: DateTime(2026, 12, 24)),
        ),
        throwsA(isA<AccessDeniedException>()),
      );
    });
  });

  group('Phase 2C1 — Homework Management', () {
    test('drafts are hidden from students/parents; submit and review enforced',
        () {
      final controller = AppController()..loadDemoPreviewData();
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);

      // Create unpublished draft for cls-10a
      final draft = HomeworkItem(
        id: 'HW-DRAFT-1',
        classId: 'cls-10a',
        subject: 'CPMAD',
        title: 'Hidden Draft Task',
        description: 'Not yet published',
        dueDate: DateTime(2026, 12, 30),
        assignedByUserId: LocalDemoData.demoTeacher.id,
        createdAt: DateTime(2026, 12, 23),
        isPublished: false,
      );
      controller.addHomework(draft);

      expect(
        controller.homeworkRepository
            .listItemsVisibleTo(LocalDemoData.demoTeacher),
        hasLength(2),
      );
      expect(
        controller.homeworkRepository.listItemsVisibleTo(
          LocalDemoData.demoStudent,
          userClassIds: {'cls-10a'},
        ),
        hasLength(1),
      );
      expect(
        controller.homeworkRepository.listItemsVisibleTo(
          LocalDemoData.demoParent,
          userClassIds: {'cls-10a'},
        ),
        hasLength(1),
      );

      // Student submits published homework HW-DEMO-01
      controller.authRepository.signInLocalSession(LocalDemoData.demoStudent);
      controller.submitHomework(
        classId: 'cls-10a',
        submission: HomeworkSubmission(
          id: 'SUB-1',
          homeworkId: 'HW-DEMO-01',
          studentId: 'STU-DEMO-001',
          status: HomeworkStatus.submitted,
          submissionText: 'Completed summary of Stateless vs Stateful widgets.',
        ),
      );

      // Parent cannot submit
      controller.authRepository.signInLocalSession(LocalDemoData.demoParent);
      expect(
        () => controller.submitHomework(
          classId: 'cls-10a',
          submission: HomeworkSubmission(
            id: 'SUB-PARENT',
            homeworkId: 'HW-DEMO-01',
            studentId: 'STU-DEMO-001',
            status: HomeworkStatus.submitted,
            submissionText: 'Parent attempt',
          ),
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Teacher reviews submission and leaves feedback
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);
      controller.reviewHomeworkSubmission(
        submissionId: 'SUB-1',
        classId: 'cls-10a',
        feedback: 'Clear explanation.',
      );

      final parentView = controller.homeworkRepository
          .listSubmissionsFor(LocalDemoData.demoParent, 'HW-DEMO-01');
      expect(parentView, hasLength(1));
      expect(parentView.single.status, HomeworkStatus.reviewed);
      expect(parentView.single.feedback, 'Clear explanation.');
    });
  });

  group('Phase 2C1 — Widget Flows', () {
    testWidgets('Student can view published homework and submit text work',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.student,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();

      expect(find.text('[DEMO] Widget Architecture Sheet'), findsOneWidget);
      await tester.tap(find.text('[DEMO] Widget Architecture Sheet'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Submit Homework'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byType(TextField),
        'My local homework submission text.',
      );
      await tester.tap(find.text('Submit Homework'));
      await tester.pumpAndSettle();

      expect(find.text('Your Submission (Submitted)'), findsOneWidget);
    });

    testWidgets('Teacher sees Attendance summary and Mark Attendance action',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.teacherFaculty,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Attend'));
      await tester.pumpAndSettle();

      expect(find.text('Attendance Management'), findsOneWidget);
      expect(find.text('Mark Attendance'), findsOneWidget);
      expect(find.text('Present'), findsWidgets);
    });
  });
}
