import 'package:flutter/material.dart';

import '../core/evaluation/classification_engine.dart';
import '../data/backend_config.dart';
import '../data/memory/local_demo_data.dart';
import '../data/memory/local_repositories.dart';
import '../domain/enums/user_role.dart';
import '../domain/models/app_user.dart';
import '../domain/models/classification_config.dart';
import '../domain/models/student_profile.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/campus_repositories.dart';

/// Central application controller holding session state, theme preference,
/// classification engine, and swappable repository dependencies.
class AppController extends ChangeNotifier {
  AppController({
    AuthRepository? authRepository,
    StudentRepository? studentRepository,
    AttendanceRepository? attendanceRepository,
    HomeworkRepository? homeworkRepository,
    FeeRepository? feeRepository,
    ResultRepository? resultRepository,
    EvaluationRepository? evaluationRepository,
    AnnouncementRepository? announcementRepository,
    ClassificationEngine? classificationEngine,
  })  : authRepository = authRepository ?? LocalAuthRepository(),
        studentRepository = studentRepository ?? LocalStudentRepository(),
        attendanceRepository =
            attendanceRepository ?? LocalAttendanceRepository(),
        homeworkRepository = homeworkRepository ?? LocalHomeworkRepository(),
        feeRepository = feeRepository ?? LocalFeeRepository(),
        resultRepository = resultRepository ?? LocalResultRepository(),
        evaluationRepository =
            evaluationRepository ?? LocalEvaluationRepository(),
        announcementRepository =
            announcementRepository ?? LocalAnnouncementRepository(),
        classificationEngine =
            classificationEngine ?? const ClassificationEngine();

  final AuthRepository authRepository;
  final StudentRepository studentRepository;
  final AttendanceRepository attendanceRepository;
  final HomeworkRepository homeworkRepository;
  final FeeRepository feeRepository;
  final ResultRepository resultRepository;
  final EvaluationRepository evaluationRepository;
  final AnnouncementRepository announcementRepository;
  final ClassificationEngine classificationEngine;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  bool _demoDataLoaded = false;
  bool get isDemoDataLoaded => _demoDataLoaded;

  bool get isFirebaseConfigured => BackendConfig.isFirebaseConfigured;
  AppUser? get currentUser => authRepository.currentUser;
  bool get isAuthenticated => currentUser != null;

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  /// Starts a clearly labeled synthetic local session using properly linked
  /// role relationships (teacher classes, student ID, parent linked ID).
  Future<void> enterLocalWorkspace({
    required UserRole role,
    String displayName = '',
    String email = '',
    bool loadDemoRecords = false,
  }) async {
    final base = LocalDemoData.userForRole(role);
    final user = AppUser(
      id: base.id,
      displayName: displayName.trim().isEmpty ? base.displayName : displayName.trim(),
      email: email.trim().isEmpty ? base.email : email.trim(),
      role: role,
      authorizedClassIds: base.authorizedClassIds,
      authorizedStudentIds: base.authorizedStudentIds,
      linkedStudentIds: base.linkedStudentIds,
      selfStudentId: base.selfStudentId,
    );

    if (loadDemoRecords && !_demoDataLoaded) {
      loadDemoPreviewData();
    }

    await authRepository.signInLocalSession(user);
    notifyListeners();
  }

  /// Loads clearly labeled synthetic demo records into local repositories
  /// for role-based academic demonstration (Admin, Teacher, Student, Parent).
  void loadDemoPreviewData() {
    if (_demoDataLoaded) return;
    for (final student in LocalDemoData.demoStudents) {
      try {
        studentRepository.add(LocalDemoData.demoAdmin, student);
      } on ValidationException {
        // Skip if already present.
      }
    }
    for (final entry in LocalDemoData.demoAttendance) {
      attendanceRepository.record(LocalDemoData.demoAdmin, entry);
    }
    for (final hw in LocalDemoData.demoHomework) {
      homeworkRepository.addItem(LocalDemoData.demoAdmin, hw);
    }
    for (final result in LocalDemoData.demoResults) {
      resultRepository.add(LocalDemoData.demoAdmin, result);
    }
    for (final fee in LocalDemoData.demoFees) {
      feeRepository.add(LocalDemoData.demoAdmin, fee);
    }
    for (final notice in LocalDemoData.demoAnnouncements) {
      announcementRepository.publish(LocalDemoData.demoAdmin, notice);
    }
    _demoDataLoaded = true;
    notifyListeners();
  }

  void addStudent(StudentProfile student) {
    final actor = currentUser;
    if (actor == null) throw const AccessDeniedException('Not authenticated.');
    studentRepository.add(actor, student);
    notifyListeners();
  }

  void updateStudent(StudentProfile student) {
    final actor = currentUser;
    if (actor == null) throw const AccessDeniedException('Not authenticated.');
    studentRepository.update(actor, student);
    notifyListeners();
  }

  void setStudentActiveStatus(String studentId, {required bool isActive}) {
    final actor = currentUser;
    if (actor == null) throw const AccessDeniedException('Not authenticated.');
    studentRepository.setActiveStatus(actor, studentId, isActive: isActive);
    notifyListeners();
  }

  void updateClassificationConfig(ClassificationConfig config) {
    final actor = currentUser;
    if (actor == null) throw const AccessDeniedException('Not authenticated.');
    evaluationRepository.updateConfig(actor, config);
    notifyListeners();
  }

  /// Resolves class IDs visible to the active user for scoped homework and
  /// announcement queries.
  Set<String> classIdsForCurrentUser() {
    final user = currentUser;
    if (user == null) return const {};
    if (user.isTeacher) return user.authorizedClassIds;
    return studentRepository
        .listVisibleTo(user)
        .map((s) => s.classId)
        .toSet();
  }

  Future<void> signOut() async {
    await authRepository.signOut();
    notifyListeners();
  }
}
