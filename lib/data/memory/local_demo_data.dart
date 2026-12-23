import '../../domain/enums/evaluation_enums.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';

/// Clearly labeled synthetic demo users and records strictly for local
/// role-based demonstration while Firebase is not connected.
///
/// Contains ZERO real student information or real institutional data.
abstract final class LocalDemoData {
  static const demoAdmin = AppUser(
    id: 'demo-admin-01',
    displayName: 'Demo Admin / HOD',
    email: 'demo.admin@meritnest.invalid',
    role: UserRole.adminHod,
  );

  static const demoTeacher = AppUser(
    id: 'demo-teacher-01',
    displayName: 'Demo Faculty (Class 10-A)',
    email: 'demo.teacher@meritnest.invalid',
    role: UserRole.teacherFaculty,
    authorizedClassIds: {'cls-10a'},
  );

  static const demoStudent = AppUser(
    id: 'demo-student-01',
    displayName: 'Demo Student 01',
    email: 'demo.student01@meritnest.invalid',
    role: UserRole.student,
    selfStudentId: 'STU-DEMO-001',
  );

  static const demoParent = AppUser(
    id: 'demo-parent-01',
    displayName: 'Demo Parent (Linked: STU-DEMO-001)',
    email: 'demo.parent01@meritnest.invalid',
    role: UserRole.parent,
    linkedStudentIds: {'STU-DEMO-001'},
  );

  static const List<AppUser> previewUsers = [
    demoAdmin,
    demoTeacher,
    demoStudent,
    demoParent,
  ];

  static AppUser userForRole(UserRole role) => switch (role) {
        UserRole.adminHod => demoAdmin,
        UserRole.teacherFaculty => demoTeacher,
        UserRole.student => demoStudent,
        UserRole.parent => demoParent,
      };

  static const List<StudentProfile> demoStudents = [
    StudentProfile(
      id: 'STU-DEMO-001',
      fullName: 'Demo Student 01',
      enrollmentNumber: 'DEMO-10A-01',
      classId: 'cls-10a',
      className: 'Grade 10',
      section: 'A',
      email: 'demo.student01@meritnest.invalid',
      contactPhone: 'Demo Contact (N/A)',
      guardianName: 'Demo Guardian 01',
      guardianRelationship: 'Parent',
      guardianContact: 'Demo Contact (N/A)',
      guardianIds: {'demo-parent-01'},
      isActive: true,
      isDemoData: true,
    ),
    StudentProfile(
      id: 'STU-DEMO-002',
      fullName: 'Demo Student 02',
      enrollmentNumber: 'DEMO-10A-02',
      classId: 'cls-10a',
      className: 'Grade 10',
      section: 'A',
      email: 'demo.student02@meritnest.invalid',
      guardianName: 'Demo Guardian 02',
      guardianRelationship: 'Guardian',
      isActive: true,
      isDemoData: true,
    ),
    StudentProfile(
      id: 'STU-DEMO-003',
      fullName: 'Demo Student 03',
      enrollmentNumber: 'DEMO-10B-01',
      classId: 'cls-10b',
      className: 'Grade 10',
      section: 'B',
      email: 'demo.student03@meritnest.invalid',
      guardianName: 'Demo Guardian 03',
      guardianRelationship: 'Parent',
      isActive: true,
      isDemoData: true,
    ),
    StudentProfile(
      id: 'STU-DEMO-004',
      fullName: 'Demo Student 04 (Inactive)',
      enrollmentNumber: 'DEMO-9A-01',
      classId: 'cls-9a',
      className: 'Grade 9',
      section: 'A',
      guardianName: 'Demo Guardian 04',
      guardianRelationship: 'Parent',
      isActive: false,
      isDemoData: true,
    ),
  ];

  static final List<AttendanceRecord> demoAttendance = [
    AttendanceRecord(
      id: 'ATT-DEMO-01',
      studentId: 'STU-DEMO-001',
      classId: 'cls-10a',
      date: DateTime(2026, 12, 22),
      status: AttendanceStatus.present,
      markedByUserId: demoTeacher.id,
      subject: 'CPMAD',
      isDemoData: true,
    ),
    AttendanceRecord(
      id: 'ATT-DEMO-02',
      studentId: 'STU-DEMO-002',
      classId: 'cls-10a',
      date: DateTime(2026, 12, 22),
      status: AttendanceStatus.present,
      markedByUserId: demoTeacher.id,
      subject: 'CPMAD',
      isDemoData: true,
    ),
    AttendanceRecord(
      id: 'ATT-DEMO-03',
      studentId: 'STU-DEMO-003',
      classId: 'cls-10b',
      date: DateTime(2026, 12, 22),
      status: AttendanceStatus.late,
      markedByUserId: demoAdmin.id,
      subject: 'Data Structures',
      isDemoData: true,
    ),
  ];

  static final List<HomeworkItem> demoHomework = [
    HomeworkItem(
      id: 'HW-DEMO-01',
      classId: 'cls-10a',
      subject: 'CPMAD',
      title: '[DEMO] Widget Architecture Sheet',
      description: 'Synthetic demo assignment scoped to Class 10-A.',
      instructions:
          'Summarize StatelessWidget vs StatefulWidget lifecycle with one concise example.',
      dueDate: DateTime(2026, 12, 28),
      assignedByUserId: demoTeacher.id,
      createdAt: DateTime(2026, 12, 20),
      isPublished: true,
      isDemoData: true,
    ),
    HomeworkItem(
      id: 'HW-DEMO-02',
      classId: 'cls-10b',
      subject: 'Algorithms',
      title: '[DEMO] Recursion Practice Set',
      description: 'Synthetic demo assignment scoped to Class 10-B.',
      instructions:
          'Write base cases and recurrence steps for factorial and binary search.',
      dueDate: DateTime(2026, 12, 29),
      assignedByUserId: demoAdmin.id,
      createdAt: DateTime(2026, 12, 21),
      isPublished: true,
      isDemoData: true,
    ),
  ];

  static final List<AcademicResult> demoResults = [
    AcademicResult(
      id: 'RES-DEMO-01',
      studentId: 'STU-DEMO-001',
      classId: 'cls-10a',
      term: 'Term 1 (DEMO)',
      subject: 'CPMAD',
      marksObtained: 86,
      maxMarks: 100,
      recordedByUserId: demoTeacher.id,
      recordedAt: DateTime(2026, 12, 15),
    ),
    AcademicResult(
      id: 'RES-DEMO-02',
      studentId: 'STU-DEMO-002',
      classId: 'cls-10a',
      term: 'Term 1 (DEMO)',
      subject: 'CPMAD',
      marksObtained: 74,
      maxMarks: 100,
      recordedByUserId: demoTeacher.id,
      recordedAt: DateTime(2026, 12, 15),
    ),
    AcademicResult(
      id: 'RES-DEMO-03',
      studentId: 'STU-DEMO-003',
      classId: 'cls-10b',
      term: 'Term 1 (DEMO)',
      subject: 'Algorithms',
      marksObtained: 79,
      maxMarks: 100,
      recordedByUserId: demoAdmin.id,
      recordedAt: DateTime(2026, 12, 15),
    ),
  ];

  static final List<FeeRecord> demoFees = [
    FeeRecord(
      id: 'FEE-DEMO-01',
      studentId: 'STU-DEMO-001',
      title: '[DEMO] Semester Tuition',
      amountDue: 25000,
      amountPaid: 25000,
      dueDate: DateTime(2026, 12, 10),
      status: FeeStatus.paid,
      term: 'Term 1 (DEMO)',
      receiptNumber: 'DEMO-RCPT-001',
    ),
    FeeRecord(
      id: 'FEE-DEMO-02',
      studentId: 'STU-DEMO-003',
      title: '[DEMO] Semester Tuition',
      amountDue: 25000,
      amountPaid: 15000,
      dueDate: DateTime(2026, 12, 10),
      status: FeeStatus.partial,
      term: 'Term 1 (DEMO)',
    ),
  ];

  static final List<Announcement> demoAnnouncements = [
    Announcement(
      id: 'ANN-DEMO-01',
      title: '[DEMO] Campus Academic Review',
      body: 'Synthetic campus-wide notice visible to all roles.',
      authorUserId: demoAdmin.id,
      createdAt: DateTime(2026, 12, 22),
      isPinned: true,
    ),
    Announcement(
      id: 'ANN-DEMO-02',
      title: '[DEMO] Class 10-A Lab Schedule',
      body: 'Synthetic notice scoped strictly to Class 10-A.',
      authorUserId: demoTeacher.id,
      createdAt: DateTime(2026, 12, 22),
      targetClassIds: const {'cls-10a'},
    ),
    Announcement(
      id: 'ANN-DEMO-03',
      title: '[DEMO] Class 10-B Seminar Notice',
      body: 'Synthetic notice scoped strictly to Class 10-B.',
      authorUserId: demoAdmin.id,
      createdAt: DateTime(2026, 12, 22),
      targetClassIds: const {'cls-10b'},
      isDemoData: true,
    ),
    Announcement(
      id: 'ANN-DEMO-04',
      title: '[DEMO] Unpublished Draft Notice',
      body: 'Admin-only draft announcement hidden from non-admin users.',
      authorUserId: demoAdmin.id,
      createdAt: DateTime(2026, 12, 23),
      isPublished: false,
      isDemoData: true,
    ),
  ];

  static final List<FacultyEvaluation> demoEvaluations = [
    FacultyEvaluation(
      id: 'EVAL-DEMO-01',
      studentId: 'STU-DEMO-001',
      classId: 'cls-10a',
      evaluatorUserId: demoTeacher.id,
      term: 'Term 1 (DEMO)',
      createdAt: DateTime(2026, 12, 18),
      status: EvaluationStatus.completed,
      criteriaScores: const {
        'attendance_demo': 88,
        'engagement_demo': 84,
      },
      criteriaLabels: const {
        'attendance_demo': 'Attendance & Punctuality',
        'engagement_demo': 'Class Engagement',
      },
      emojiFeedback: EmojiRating.strong,
      comments:
          '[DEMO] Consistent participation and timely coursework submission.',
      visibleToParent: true,
      appliedPolicyVersion: 1,
      recordedTier: PerformanceTier.unconfigured,
      recordedWeightedScore: 86.0,
      isDemoData: true,
    ),
    FacultyEvaluation(
      id: 'EVAL-DEMO-02',
      studentId: 'STU-DEMO-001',
      classId: 'cls-10a',
      evaluatorUserId: demoTeacher.id,
      term: 'Mid-Term (DEMO Draft)',
      createdAt: DateTime(2026, 12, 22),
      status: EvaluationStatus.draft,
      criteriaScores: const {'attendance_demo': 90},
      criteriaLabels: const {'attendance_demo': 'Attendance & Punctuality'},
      emojiFeedback: EmojiRating.developing,
      comments: '[DEMO] Draft note — hidden from student and parent accounts.',
      visibleToParent: false,
      appliedPolicyVersion: 1,
      recordedTier: PerformanceTier.incomplete,
      isDemoData: true,
    ),
  ];

  static const List<(String id, String name)> standardClasses = [
    ('cls-9a', 'Grade 9'),
    ('cls-10a', 'Grade 10'),
    ('cls-10b', 'Grade 10'),
    ('cls-11a', 'Grade 11'),
    ('cls-12a', 'Grade 12'),
  ];
}
