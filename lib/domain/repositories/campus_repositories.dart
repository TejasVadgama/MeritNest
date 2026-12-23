import '../models/academic_result.dart';
import '../models/announcement.dart';
import '../models/app_user.dart';
import '../models/attendance_record.dart';
import '../models/classification_config.dart';
import '../models/faculty_evaluation.dart';
import '../models/fee_record.dart';
import '../models/homework_item.dart';
import '../models/student_profile.dart';

abstract interface class StudentRepository {
  List<StudentProfile> listVisibleTo(AppUser user, {bool includeInactive = true});
  StudentProfile? findById(AppUser user, String studentId);
  void add(AppUser actor, StudentProfile student);
  void update(AppUser actor, StudentProfile student);
  void setActiveStatus(
    AppUser actor,
    String studentId, {
    required bool isActive,
  });
}

abstract interface class AttendanceRepository {
  List<AttendanceRecord> listVisibleTo(AppUser user);
  void record(AppUser actor, AttendanceRecord entry);
  void update(AppUser actor, AttendanceRecord entry);
}

abstract interface class HomeworkRepository {
  List<HomeworkItem> listItemsVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  });
  void addItem(AppUser actor, HomeworkItem item);
  void updateItem(AppUser actor, HomeworkItem item);
  List<HomeworkSubmission> listSubmissionsFor(AppUser user, String homeworkId);
  void submitWork(
    AppUser actor,
    HomeworkSubmission submission, {
    required String classId,
    Set<String> userClassIds = const {},
  });
  void reviewSubmission(
    AppUser actor, {
    required String submissionId,
    required String classId,
    required String feedback,
  });
}

abstract interface class FeeRepository {
  List<FeeRecord> listVisibleTo(AppUser user);
  void add(AppUser actor, FeeRecord record);
  void update(AppUser actor, FeeRecord record);
}

abstract interface class ResultRepository {
  List<AcademicResult> listVisibleTo(AppUser user);
  void add(AppUser actor, AcademicResult result);
  void update(AppUser actor, AcademicResult result);
}

abstract interface class EvaluationRepository {
  ClassificationConfig get config;
  List<ClassificationConfig> get policyHistory;
  void updateConfig(AppUser actor, ClassificationConfig nextConfig);
  List<FacultyEvaluation> listVisibleTo(AppUser user);
  void add(AppUser actor, FacultyEvaluation evaluation);
  void update(AppUser actor, FacultyEvaluation evaluation);
}

abstract interface class AnnouncementRepository {
  List<Announcement> listVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  });
  void publish(AppUser actor, Announcement announcement);
  void update(AppUser actor, Announcement announcement);
  void archive(AppUser actor, String announcementId);
}
