# MeritNest — Architecture & Engineering Specification

**Project:** MeritNest – Student Performance & Campus Management  
**Tagline:** *Every Student. Every Achievement. Every Step Forward.*  
**Initial Target:** Android (Flutter 3.47.5 / Dart 3.13.4, API 37 emulator verified)  
**Backend Status:** **Not Connected (Awaiting Firebase Configuration).** All backend boundaries are implemented behind repository interfaces with honest unconfigured/local-workspace adapters. No fake Firebase credentials or simulated cloud claims exist.

---

## 1. Architectural Pattern

MeritNest uses a **Feature-First Clean Architecture** with strict separation between:

- **Core (`lib/core/`)** — Theme tokens, typography, spacing, reusable widgets, RBAC policy engine, configurable performance classification engine, navigation router, and app-wide constants.
- **Domain (`lib/domain/`)** — Pure Dart immutable models, enums, access-scope definitions, and repository interfaces (no Flutter UI imports, no Firebase imports).
- **Data (`lib/data/`)** — Repository implementations. Today: local in-memory repositories strictly for Stage-1 interactive testing and workflow verification (starting empty with explicit backend-pending status). Later: Cloud Firestore, Firebase Auth, and Firebase Cloud Messaging implementations dropped into the exact same interfaces.
- **Features (`lib/features/`)** — Cohesive feature modules with screens, controllers, and feature-specific widgets:
  - `auth` — Sign-in, role-selection notice (clearly gated as local preview when Firebase is not configured), session management, account status.
  - `dashboard` — Role-tailored overview dashboards (Admin/HOD, Teacher/Faculty, Student, Parent).
  - `students` — Student directory, profiles, class/section enrollment, guardian linking (scoped by RBAC).
  - `attendance` — Daily/subject attendance marking, summaries, and student history.
  - `homework` — Assignment creation, due dates, submissions, and review status.
  - `fees` — Fee structure items, payment status, receipts/dues visibility (Admin/HOD, Student own, Parent linked).
  - `results` — Academic exam results, subject marks, term summaries.
  - `evaluations` — Structured faculty evaluation, emoji-based performance feedback, rubric items, completeness tracking, and configurable Bronze/Silver/Gold classification preview.
  - `performance_history` — Longitudinal timeline combining evaluations, attendance trends, homework completion, and results.
  - `announcements` — Targeted institution/class/role announcements and notification inbox (FCM-ready).
  - `settings` — Institution evaluation policy configuration (thresholds, weights, approval status), backend connection status, and profile/sign-out.

---

## 2. Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                     # MaterialApp root, Theme, Routing, AppScope
│   ├── app_scope.dart               # InheritedNotifier exposing AppController
│   ├── app_controller.dart          # Session, active role/user, repositories, theme
│   └── app_router.dart              # Typed route definitions & RBAC route guards
├── core/
│   ├── constants/
│   │   ├── app_strings.dart         # Brand name, tagline, module labels
│   │   └── app_routes.dart          # Route path constants
│   ├── security/
│   │   └── access_policy.dart       # Centralized RBAC & data-privacy enforcement
│   ├── evaluation/
│   │   └── classification_engine.dart # Configurable Bronze/Silver/Gold classifier
│   ├── theme/
│   │   ├── app_colors.dart          # Color tokens & tier palette
│   │   └── app_theme.dart           # Material 3 ThemeData (light & dark)
│   └── widgets/
│       ├── app_scaffold_shell.dart  # Role-aware adaptive navigation shell
│       ├── backend_status_banner.dart # Honest Firebase-not-connected indicator
│       ├── empty_state_card.dart    # Consistent empty/no-data state
│       ├── metric_card.dart         # Dashboard KPI card
│       ├── section_header.dart      # Consistent section title + optional action
│       └── tier_badge.dart          # Bronze / Silver / Gold / Incomplete / Unconfigured badge
├── domain/
│   ├── enums/
│   │   ├── user_role.dart           # adminHod, teacherFaculty, student, parent
│   │   ├── evaluation_enums.dart    # EmojiRating, PerformanceTier, EvaluationStatus
│   │   └── record_enums.dart        # AttendanceStatus, HomeworkStatus, FeeStatus, etc.
│   ├── models/
│   │   ├── app_user.dart            # Authenticated user + authorization scopes
│   │   ├── student_profile.dart     # Student record with class & guardian links
│   │   ├── attendance_record.dart   # Date, class, student, status, markedBy
│   │   ├── homework_item.dart       # Assignment & HomeworkSubmission
│   │   ├── fee_record.dart          # Fee item, amount, dueDate, status
│   │   ├── academic_result.dart     # Exam term, subject score, grade
│   │   ├── faculty_evaluation.dart  # Criteria ratings, emoji feedback, completeness
│   │   ├── classification_config.dart # Admin-configurable, approval-gated thresholds
│   │   └── announcement.dart        # Title, body, audience roles/classes, timestamp
│   └── repositories/
│       ├── auth_repository.dart
│       ├── student_repository.dart
│       ├── attendance_repository.dart
│       ├── homework_repository.dart
│       ├── fee_repository.dart
│       ├── result_repository.dart
│       ├── evaluation_repository.dart
│       └── announcement_repository.dart
├── data/
│   ├── backend_config.dart          # Explicit Firebase config status (false until provided)
│   └── memory/
│       ├── local_repositories.dart  # Empty-by-default in-memory repositories (swappable)
│       └── local_auth_repository.dart
└── features/
    ├── auth/
    │   └── auth_screen.dart
    ├── dashboard/
    │   └── dashboard_screen.dart
    ├── students/
    │   └── students_screen.dart
    ├── attendance/
    │   └── attendance_screen.dart
    ├── homework/
    │   └── homework_screen.dart
    ├── fees/
    │   └── fees_screen.dart
    ├── results/
    │   └── results_screen.dart
    ├── evaluations/
    │   └── evaluations_screen.dart
    ├── performance_history/
    │   └── performance_history_screen.dart
    ├── announcements/
    │   └── announcements_screen.dart
    └── settings/
        └── settings_screen.dart
```

---

## 3. Role Architecture & Data Privacy Matrix

All authorization checks are centralized in `AccessPolicy` (`lib/core/security/access_policy.dart`) AND will be mirrored in **Cloud Firestore Security Rules** once Firebase is connected. UI hiding alone is never treated as security.

| Module / Action | Admin / HOD | Teacher / Faculty | Student | Parent |
| :--- | :---: | :---: | :---: | :---: |
| Manage users, roles, classes | Full | None | None | None |
| Configure Bronze/Silver/Gold rules | Full | Read only | None | None |
| View student records | All | Assigned class/section students only | Self only | Linked child(ren) only |
| Mark/edit attendance | Full | Assigned students only | View self only | View linked child only |
| Create/review homework | Full | Assigned classes only | View/submit self only | View linked child only |
| Manage fee records | Full | None | View self only | View linked child only |
| Manage academic results | Full | Assigned subjects/students only | View self only | View linked child only |
| Submit faculty evaluation | Full | Assigned students only | None | None |
| View evaluations & history | All | Assigned students only | View self only | View linked child (if permitted) |
| Publish announcements | Institution-wide & targeted | Assigned classes | Read targeted | Read targeted |

### Key Privacy Invariants
1. **Teachers** carry `authorizedClassIds` and `authorizedStudentIds`; every query and mutation checks authorization.
2. **Students** carry `linkedStudentId` equal to their own student ID; cannot query or view peer records.
3. **Parents** carry `linkedStudentIds` (supports multiple children); only permitted child fields are returned.
4. **Incomplete evaluations never default to Bronze.** The classifier explicitly returns `PerformanceTier.incomplete` when required criteria are missing, or `PerformanceTier.unconfigured` when institutional policy thresholds are not yet approved by Admin/HOD.

---

## 4. Navigation Strategy

1. **Auth Gate (`AppRouter`):**
   - Unauthenticated → `AuthScreen` (explicitly reports Firebase is not yet configured; allows inspecting the app shell via clearly labeled local session creation or awaits real auth).
   - Authenticated → `AppScaffoldShell` with bottom navigation (compact mobile) / navigation rail (tablet/wide), tailored dynamically to the active `UserRole`.
2. **Role-Tailored Primary Destinations (max 5 in bottom bar):**
   - **Admin/HOD:** Dashboard, Students, Evaluations, Operations (Attendance/Homework/Fees/Results/Announcements hub), Settings.
   - **Teacher/Faculty:** Dashboard, Students, Attendance, Evaluations, More (Homework/Results/Announcements/Settings).
   - **Student:** Dashboard, Homework, Performance (Evaluations & History), Results, More (Attendance/Fees/Announcements/Settings).
   - **Parent:** Dashboard, Performance, Attendance, Fees, More (Homework/Results/Announcements/Settings).
3. **Deep Linking & Route Guards:**
   - Every secondary route goes through `AccessPolicy` before building the screen; unauthorized access renders a clean `AccessDeniedScreen`.

---

## 5. Configurable Bronze / Silver / Gold Classification Engine

- No hardcoded institutional thresholds are assumed as final policy.
- `ClassificationConfig` holds:
  - `isApproved` (boolean — defaults to `false` until Admin/HOD approves policy)
  - `approvedBy` & `approvedAt`
  - `requiredCriteriaIds` (all required evaluation criteria that must be completed)
  - `goldMinScore` (nullable until configured)
  - `silverMinScore` (nullable until configured)
  - `bronzeMinScore` (nullable until configured)
- Evaluation outcomes:
  - `incomplete` — Missing one or more required criteria or marked draft/incomplete. **Never assigned Bronze.**
  - `unconfigured` — Evaluation is complete, but the institution has not yet configured/approved classification thresholds.
  - `gold` / `silver` / `bronze` — Assigned **only** when evaluation is complete AND an approved `ClassificationConfig` exists.
  - `belowThreshold` — Complete evaluation whose score falls below the approved Bronze minimum (if defined), kept distinct from incomplete work.

---

## 6. Development Phases

- **Phase 0 (Complete):** Environment inspection & architecture blueprint.
- **Phase 1 (Current):** Core theme, design system, domain models, RBAC `AccessPolicy`, configurable `ClassificationEngine`, swappable empty repositories, auth gate, role-aware navigation shell, unit & widget tests.
- **Phase 2:** Full interactive local CRUD workflows for Student Management, Attendance, Homework, Fees, Results, and Announcements (strictly scoped by RBAC, validated forms, real state persistence across screens).
- **Phase 3:** Full Faculty Evaluation workflow (structured rubric + emoji feedback), Admin/HOD Classification Policy editor with approval gating, and longitudinal Performance History views & summary reports.
- **Phase 4:** Firebase integration (once credentials are supplied) — `flutterfire configure`, Firebase Auth, Cloud Firestore repositories, Firestore Security Rules matching `AccessPolicy`, FCM notifications.
- **Phase 5:** QA, accessibility, Android release configuration (unique `applicationId`, signing, app icon, splash), integration tests, and Android build verification.
