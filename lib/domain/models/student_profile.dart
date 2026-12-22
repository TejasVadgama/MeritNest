/// Core student profile record.
///
/// Permanent deletion is intentionally omitted in favor of deactivation via
/// [isActive] to preserve academic and evaluation history.
class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.fullName,
    required this.enrollmentNumber,
    required this.classId,
    required this.className,
    this.section = '',
    this.email,
    this.contactPhone,
    this.guardianName,
    this.guardianRelationship,
    this.guardianContact,
    this.guardianIds = const {},
    this.isActive = true,
    this.isDemoData = false,
  });

  final String id;
  final String fullName;
  final String enrollmentNumber;
  final String classId;
  final String className;
  final String section;
  final String? email;
  final String? contactPhone;
  final String? guardianName;
  final String? guardianRelationship;
  final String? guardianContact;
  final Set<String> guardianIds;
  final bool isActive;
  final bool isDemoData;

  String get classLabel => section.isEmpty ? className : '$className - $section';

  StudentProfile copyWith({
    String? id,
    String? fullName,
    String? enrollmentNumber,
    String? classId,
    String? className,
    String? section,
    String? email,
    String? contactPhone,
    String? guardianName,
    String? guardianRelationship,
    String? guardianContact,
    Set<String>? guardianIds,
    bool? isActive,
    bool? isDemoData,
  }) {
    return StudentProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      enrollmentNumber: enrollmentNumber ?? this.enrollmentNumber,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      section: section ?? this.section,
      email: email ?? this.email,
      contactPhone: contactPhone ?? this.contactPhone,
      guardianName: guardianName ?? this.guardianName,
      guardianRelationship: guardianRelationship ?? this.guardianRelationship,
      guardianContact: guardianContact ?? this.guardianContact,
      guardianIds: guardianIds ?? this.guardianIds,
      isActive: isActive ?? this.isActive,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
