/// Primary user roles supported by MeritNest.
///
/// Internal enum names (`adminHod`, `teacherFaculty`, `student`, `parent`)
/// are preserved for Cloud Firestore & SQLite compatibility.
enum UserRole {
  adminHod(
    'Principal / HOD',
    'Institution-wide academic & campus administration',
  ),
  teacherFaculty(
    'Teacher / Faculty',
    'Assigned classes, attendance, homework & evaluations',
  ),
  student(
    'Student',
    'Personal performance, homework, attendance & results',
  ),
  parent(
    'Parent',
    'Linked student progress, attendance, fees & updates',
  );

  const UserRole(this.label, this.description);

  final String label;
  final String description;
}
