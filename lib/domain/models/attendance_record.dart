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
    this.isDemoData = false,
  });

  final String id;
  final String studentId;
  final String classId;
  final DateTime date;
  final AttendanceStatus status;
  final String markedByUserId;
  final String subject;
  final String remarks;
  final bool isDemoData;

  /// Normalized calendar date key (`YYYY-MM-DD`) used for duplicate detection.
  String get dateKey =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Unique logical key preventing duplicate attendance for the same student,
  /// class, date, and subject.
  String get duplicateKey =>
      '${studentId.trim().toLowerCase()}|'
      '${classId.trim().toLowerCase()}|'
      '$dateKey|'
      '${subject.trim().toLowerCase()}';

  AttendanceRecord copyWith({
    String? id,
    String? studentId,
    String? classId,
    DateTime? date,
    AttendanceStatus? status,
    String? markedByUserId,
    String? subject,
    String? remarks,
    bool? isDemoData,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      classId: classId ?? this.classId,
      date: date ?? this.date,
      status: status ?? this.status,
      markedByUserId: markedByUserId ?? this.markedByUserId,
      subject: subject ?? this.subject,
      remarks: remarks ?? this.remarks,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
