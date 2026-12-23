import '../enums/record_enums.dart';

/// Fee ledger item for an individual student.
///
/// Online payment processing is intentionally omitted until a verified payment
/// gateway is integrated.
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
    this.isDemoData = false,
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
  final bool isDemoData;

  double get balance => (amountDue - amountPaid).clamp(0, double.infinity);

  FeeRecord copyWith({
    String? id,
    String? studentId,
    String? title,
    double? amountDue,
    double? amountPaid,
    DateTime? dueDate,
    FeeStatus? status,
    String? term,
    String? receiptNumber,
    bool? isDemoData,
  }) {
    return FeeRecord(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      title: title ?? this.title,
      amountDue: amountDue ?? this.amountDue,
      amountPaid: amountPaid ?? this.amountPaid,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      term: term ?? this.term,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
