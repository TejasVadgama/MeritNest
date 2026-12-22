/// Academic exam/assessment result for a student and subject.
class AcademicResult {
  const AcademicResult({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.term,
    required this.subject,
    required this.marksObtained,
    required this.maxMarks,
    required this.recordedByUserId,
    required this.recordedAt,
    this.remarks = '',
  });

  final String id;
  final String studentId;
  final String classId;
  final String term;
  final String subject;
  final double marksObtained;
  final double maxMarks;
  final String recordedByUserId;
  final DateTime recordedAt;
  final String remarks;

  double? get percentage =>
      maxMarks > 0 ? (marksObtained / maxMarks) * 100.0 : null;
}
