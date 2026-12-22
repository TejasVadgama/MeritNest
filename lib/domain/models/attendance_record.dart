import '../enums/record_enums.dart';

/// Daily or subject attendance entry for a single student.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.date,
    required this.status,
    required this.markedByUserId,
    this.subject = '',
    this.remarks = '',
  });

  final String id;
  final String studentId;
  final String classId;
  final DateTime date;
  final AttendanceStatus status;
  final String markedByUserId;
  final String subject;
  final String remarks;
}
