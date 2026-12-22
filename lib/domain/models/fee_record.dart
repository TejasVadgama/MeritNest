import '../enums/record_enums.dart';

/// Fee ledger item for an individual student.
class FeeRecord {
  const FeeRecord({
    required this.id,
    required this.studentId,
    required this.title,
    required this.amountDue,
    required this.amountPaid,
    required this.dueDate,
    required this.status,
    this.term = '',
    this.receiptNumber,
  });

  final String id;
  final String studentId;
  final String title;
  final double amountDue;
  final double amountPaid;
  final DateTime dueDate;
  final FeeStatus status;
  final String term;
  final String? receiptNumber;

  double get balance => (amountDue - amountPaid).clamp(0, double.infinity);
}
