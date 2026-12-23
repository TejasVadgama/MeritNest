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
    this.isDemoData = false,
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
  final bool isDemoData;

  double? get percentage =>
      maxMarks > 0 ? (marksObtained / maxMarks) * 100.0 : null;

  AcademicResult copyWith({
    String? id,
    String? studentId,
    String? classId,
    String? term,
    String? subject,
    double? marksObtained,
    double? maxMarks,
    String? recordedByUserId,
    DateTime? recordedAt,
    String? remarks,
    bool? isDemoData,
  }) {
    return AcademicResult(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      classId: classId ?? this.classId,
      term: term ?? this.term,
      subject: subject ?? this.subject,
      marksObtained: marksObtained ?? this.marksObtained,
      maxMarks: maxMarks ?? this.maxMarks,
      recordedByUserId: recordedByUserId ?? this.recordedByUserId,
      recordedAt: recordedAt ?? this.recordedAt,
      remarks: remarks ?? this.remarks,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
