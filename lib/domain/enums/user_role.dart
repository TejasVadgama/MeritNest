/// Primary user roles supported by MeritNest.
enum UserRole {
  adminHod('Admin / HOD', 'Institution-wide academic & campus administration'),
  teacherFaculty('Teacher / Faculty', 'Assigned classes, attendance, homework & evaluations'),
  student('Student', 'Personal performance, homework, attendance & results'),
  parent('Parent', 'Linked child progress, attendance, fees & updates');

  const UserRole(this.label, this.description);

  final String label;
  final String description;
}
