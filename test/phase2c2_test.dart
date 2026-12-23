import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/fee_record.dart';

void main() {
  group('Phase 2C2 — Academic Results', () {
    test('supports create/edit, rejects invalid marks and unauthorized classes',
        () {
      final controller = AppController()..loadDemoPreviewData();
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);

      // Invalid marks (> maxMarks)
      expect(
        () => controller.addResult(
          AcademicResult(
            id: 'RES-BAD-1',
            studentId: 'STU-DEMO-001',
            classId: 'cls-10a',
            term: 'Term 2',
            subject: 'CPMAD',
            marksObtained: 110,
            maxMarks: 100,
            recordedByUserId: LocalDemoData.demoTeacher.id,
            recordedAt: DateTime(2026),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Negative marks rejected
      expect(
        () => controller.addResult(
          AcademicResult(
            id: 'RES-BAD-2',
            studentId: 'STU-DEMO-001',
            classId: 'cls-10a',
            term: 'Term 2',
            subject: 'CPMAD',
            marksObtained: -5,
            maxMarks: 100,
            recordedByUserId: LocalDemoData.demoTeacher.id,
            recordedAt: DateTime(2026),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Unassigned class rejected
      expect(
        () => controller.addResult(
          AcademicResult(
            id: 'RES-UNAUTH',
            studentId: 'STU-DEMO-003',
            classId: 'cls-10b',
            term: 'Term 2',
            subject: 'Algorithms',
            marksObtained: 70,
            maxMarks: 100,
            recordedByUserId: LocalDemoData.demoTeacher.id,
            recordedAt: DateTime(2026),
          ),
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Valid create & update for assigned class
      final created = AcademicResult(
        id: 'RES-VALID',
        studentId: 'STU-DEMO-001',
        classId: 'cls-10a',
        term: 'Term 2',
        subject: 'CPMAD',
        marksObtained: 80,
        maxMarks: 100,
        recordedByUserId: LocalDemoData.demoTeacher.id,
        recordedAt: DateTime(2026),
      );
      controller.addResult(created);
      controller.updateResult(created.copyWith(marksObtained: 92));

      expect(
        controller.resultRepository
            .listVisibleTo(LocalDemoData.demoStudent)
            .firstWhere((r) => r.id == 'RES-VALID')
            .marksObtained,
        92,
      );

      // Student & Parent are read-only
      controller.authRepository.signInLocalSession(LocalDemoData.demoStudent);
      expect(
        () => controller.addResult(created.copyWith(id: 'RES-STU')),
        throwsA(isA<AccessDeniedException>()),
      );
      controller.authRepository.signInLocalSession(LocalDemoData.demoParent);
      expect(
        () => controller.updateResult(created.copyWith(marksObtained: 100)),
        throwsA(isA<AccessDeniedException>()),
      );
    });
  });

  group('Phase 2C2 — Fee Management', () {
    test('enforces Admin-only mutations, valid amounts, and parent scoping', () {
      final controller = AppController()..loadDemoPreviewData();

      // Teacher cannot view or mutate fees
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoTeacher),
        isEmpty,
      );
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);
      expect(
        () => controller.addFeeRecord(
          FeeRecord(
            id: 'FEE-T',
            studentId: 'STU-DEMO-001',
            title: 'Lab Fee',
            amountDue: 500,
            amountPaid: 0,
            dueDate: DateTime(2026),
            status: FeeStatus.pending,
          ),
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Parent sees linked child STU-DEMO-001 only
      final parentFees =
          controller.feeRepository.listVisibleTo(LocalDemoData.demoParent);
      expect(parentFees, hasLength(1));
      expect(parentFees.single.studentId, 'STU-DEMO-001');

      // Admin can create/update but invalid overpayment is rejected
      controller.authRepository.signInLocalSession(LocalDemoData.demoAdmin);
      expect(
        () => controller.addFeeRecord(
          FeeRecord(
            id: 'FEE-OVER',
            studentId: 'STU-DEMO-001',
            title: 'Lab Fee',
            amountDue: 500,
            amountPaid: 600,
            dueDate: DateTime(2026),
            status: FeeStatus.paid,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      final fee = FeeRecord(
        id: 'FEE-NEW',
        studentId: 'STU-DEMO-001',
        title: 'Library Fee',
        amountDue: 1000,
        amountPaid: 400,
        dueDate: DateTime(2026, 12, 31),
        status: FeeStatus.partial,
      );
      controller.addFeeRecord(fee);
      controller.updateFeeRecord(
        fee.copyWith(amountPaid: 1000, status: FeeStatus.paid),
      );
      expect(
        controller.feeRepository
            .listVisibleTo(LocalDemoData.demoParent)
            .firstWhere((f) => f.id == 'FEE-NEW')
            .status,
        FeeStatus.paid,
      );
    });
  });

  group('Phase 2C2 — Announcements', () {
    test('drafts and archived hidden from non-admins; targeting enforced', () {
      final controller = AppController()..loadDemoPreviewData();

      // Demo dataset has 4 announcements:
      // 1 campus-wide, 1 cls-10a, 1 cls-10b, 1 unpublished draft
      expect(
        controller.announcementRepository
            .listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(4),
      );
      expect(
        controller.announcementRepository.listVisibleTo(
          LocalDemoData.demoStudent,
          userClassIds: {'cls-10a'},
        ),
        hasLength(2),
      );
      expect(
        controller.announcementRepository.listVisibleTo(
          LocalDemoData.demoTeacher,
          userClassIds: {'cls-10a'},
        ),
        hasLength(2),
      );

      // Non-admin cannot publish or archive
      controller.authRepository.signInLocalSession(LocalDemoData.demoTeacher);
      expect(
        () => controller.publishAnnouncement(
          Announcement(
            id: 'ANN-T',
            title: 'Unauthorized',
            body: 'Should fail',
            authorUserId: LocalDemoData.demoTeacher.id,
            createdAt: DateTime(2026),
          ),
        ),
        throwsA(isA<AccessDeniedException>()),
      );

      // Admin archives ANN-DEMO-01 -> hidden from students
      controller.authRepository.signInLocalSession(LocalDemoData.demoAdmin);
      controller.archiveAnnouncement('ANN-DEMO-01');
      expect(
        controller.announcementRepository.listVisibleTo(
          LocalDemoData.demoStudent,
          userClassIds: {'cls-10a'},
        ),
        hasLength(1),
      );
    });
  });

  group('Phase 2C2 — Widget Flows', () {
    testWidgets('Student views own results and cannot add results',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.student,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Results'));
      await tester.pumpAndSettle();

      expect(find.text('86 / 100'), findsOneWidget);
      expect(find.text('Add Result'), findsNothing);
    });

    testWidgets('Parent sees linked child fee record and record-only banner',
        (tester) async {
      final controller = AppController();
      await controller.enterLocalWorkspace(
        role: UserRole.parent,
        loadDemoRecords: true,
      );
      await tester.pumpWidget(MeritNestApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fees'));
      await tester.pumpAndSettle();

      expect(find.text('[DEMO] Semester Tuition'), findsOneWidget);
      expect(find.textContaining('online payments are not connected'), findsOneWidget);
      expect(find.text('Add Fee'), findsNothing);
    });
  });
}
