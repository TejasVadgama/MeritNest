/// Daily or session attendance status.
enum AttendanceStatus {
  present('Present'),
  absent('Absent'),
  late('Late'),
  excused('Excused');

  const AttendanceStatus(this.label);

  final String label;
}

/// Status of a student's homework submission.
enum HomeworkStatus {
  assigned('Assigned'),
  submitted('Submitted'),
  reviewed('Reviewed'),
  overdue('Overdue');

  const HomeworkStatus(this.label);

  final String label;
}

/// Status of a student fee record.
enum FeeStatus {
  pending('Pending'),
  partial('Partial'),
  paid('Paid'),
  overdue('Overdue');

  const FeeStatus(this.label);

  final String label;
}
