import '../enums/record_enums.dart';

/// Homework assignment created for a class/section.
class HomeworkItem {
  const HomeworkItem({
    required this.id,
    required this.classId,
    required this.subject,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.assignedByUserId,
    required this.createdAt,
  });

  final String id;
  final String classId;
  final String subject;
  final String title;
  final String description;
  final DateTime dueDate;
  final String assignedByUserId;
  final DateTime createdAt;
}

/// Student-level submission state for a [HomeworkItem].
class HomeworkSubmission {
  const HomeworkSubmission({
    required this.id,
    required this.homeworkId,
    required this.studentId,
    required this.status,
    this.submittedAt,
    this.feedback = '',
  });

  final String id;
  final String homeworkId;
  final String studentId;
  final HomeworkStatus status;
  final DateTime? submittedAt;
  final String feedback;
}
