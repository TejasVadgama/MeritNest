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
    this.instructions = '',
    this.isPublished = true,
    this.isDemoData = false,
  });

  final String id;
  final String classId;
  final String subject;
  final String title;
  final String description;
  final String instructions;
  final DateTime dueDate;
  final String assignedByUserId;
  final DateTime createdAt;

  /// Draft/unpublished homework is hidden from students and parents.
  final bool isPublished;
  final bool isDemoData;

  HomeworkItem copyWith({
    String? id,
    String? classId,
    String? subject,
    String? title,
    String? description,
    String? instructions,
    DateTime? dueDate,
    String? assignedByUserId,
    DateTime? createdAt,
    bool? isPublished,
    bool? isDemoData,
  }) {
    return HomeworkItem(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      subject: subject ?? this.subject,
      title: title ?? this.title,
      description: description ?? this.description,
      instructions: instructions ?? this.instructions,
      dueDate: dueDate ?? this.dueDate,
      assignedByUserId: assignedByUserId ?? this.assignedByUserId,
      createdAt: createdAt ?? this.createdAt,
      isPublished: isPublished ?? this.isPublished,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}

/// Student-level submission state for a [HomeworkItem].
///
/// Uses local text-based content until Firebase Storage is configured.
class HomeworkSubmission {
  const HomeworkSubmission({
    required this.id,
    required this.homeworkId,
    required this.studentId,
    required this.status,
    this.classId = '',
    this.submissionText = '',
    this.submittedAt,
    this.feedback = '',
    this.isDemoData = false,
  });

  final String id;
  final String homeworkId;
  final String studentId;
  final String classId;
  final HomeworkStatus status;
  final String submissionText;
  final DateTime? submittedAt;
  final String feedback;
  final bool isDemoData;

  HomeworkSubmission copyWith({
    String? id,
    String? homeworkId,
    String? studentId,
    String? classId,
    HomeworkStatus? status,
    String? submissionText,
    DateTime? submittedAt,
    String? feedback,
    bool? isDemoData,
  }) {
    return HomeworkSubmission(
      id: id ?? this.id,
      homeworkId: homeworkId ?? this.homeworkId,
      studentId: studentId ?? this.studentId,
      classId: classId ?? this.classId,
      status: status ?? this.status,
      submissionText: submissionText ?? this.submissionText,
      submittedAt: submittedAt ?? this.submittedAt,
      feedback: feedback ?? this.feedback,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
