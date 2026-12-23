# MeritNest — Phase 6 Project Acceptance Audit

**Firebase Project:** `meritnest-77d0b` (`asia-south1`, Spark Free Plan)  
**Android Package:** `com.meritnest.app`  
**Local Database:** SQLite (`meritnest_local.db`, schema v2 with `sync_queue`)

---

## Acceptance-Criteria Checklist

| Requirement | Status | Evidence | Test Result | Remaining Work |
| :--- | :---: | :--- | :---: | :--- |
| Firebase initialization (`meritnest-77d0b`) | Verified Live | `firebase_bootstrap.dart`, `p5_auth_connected.png` | Pass | None |
| Email/Password Sign In, Student Registration, Password Reset UI | Implemented | `lib/features/auth/auth_screen.dart`, `firebase_auth_repository.dart` | Widget + Unit Pass | Live E2E sign-in test with provisioned Admin/Teacher/Student/Parent accounts |
| Public signup restricted to least-privilege `student` role | Verified | `firebase_auth_repository.dart` + `firestore.rules` (`users` create rule) | Pass | None |
| Admin/HOD provisioning guide (no client Admin SDK keys) | Complete | `ADMIN_PROVISIONING.md` | Verified | Manual Console creation of first Admin/HOD UID document |
| Student Management CRUD + Search + Filter + Deactivate | Complete | `lib/features/students/*`, `phase2a_test.dart` | Pass | None |
| Configurable Bronze/Silver/Gold Policy Editor + History | Complete | `classification_policy_screen.dart`, `classification_engine.dart` | Pass | Institution must enter & approve actual thresholds |
| Incomplete evaluations never default to Bronze | Verified | `classification_engine_test.dart`, `phase2b_test.dart` | Pass | None |
| Faculty Evaluation & Emoji Feedback (text-paired) | Complete | `evaluation_form_screen.dart`, `evaluations_screen.dart`, `emoji_feedback.dart` | Pass | None |
| Performance History (grouped by term, category breakdown) | Complete | `performance_history_screen.dart`, `p2b_student_history.png` | Pass | None |
| Draft evaluations hidden from Student & Parent | Verified | `access_policy.dart`, `firestore.rules`, `phase2b_test.dart` | Pass | None |
| Attendance batch marking, editing, duplicate prevention | Complete | `attendance_screen.dart`, SQLite `UNIQUE(duplicate_key)` | Pass | None |
| Homework create/edit/publish, local text submit, review | Complete | `lib/features/homework/*`, `phase2c1_test.dart` | Pass | Cloud file attachments await approved zero-cost storage |
| Academic Results CRUD + validation (no invented pass marks) | Complete | `results_screen.dart`, `phase2c2_test.dart` | Pass | None |
| Fee Record Management (no fake payments, Teacher blocked) | Complete | `fees_screen.dart`, `firestore.rules`, `phase2c2_test.dart` | Pass | Real payment gateway out of Spark scope |
| Announcements (targeting, draft/archived privacy) | Complete | `announcements_screen.dart`, `firestore.rules` | Pass | None |
| Persistent SQLite storage across process restart | Verified Live | `meritnest_database.dart`, `p4_seeded.png` → `p4_reopened_proof.png` | Pass | None |
| SQLite ↔ Firestore Sync Queue wired into `AppController` | Complete | `app_controller.dart`, `sync_engine.dart`, `phase6_auth_sync_test.dart` | Pass | Live two-device conflict E2E test after Admin provisioning |
| Synthetic DEMO records excluded from cloud upload | Verified | `sync_engine.dart`, `phase5_sync_test.dart`, `phase6_auth_sync_test.dart` | Pass | None |
| Firestore Security Rules & Indexes deployed | Verified Live | `firebase.cmd deploy` → `+ Deploy complete!` on `meritnest-77d0b` | Deployed | Emulator Suite rules test suite optional before release |
| FCM permission, registration, topics & payload routing | Implemented | `fcm_notification_service.dart`, `settings_screen.dart`, `phase3_firebase_test.dart` | Unit Pass | **Spark limit:** Automated push dispatch requires an external trusted sender (no paid Cloud Functions) |
| Spark Free-Plan Compliance | Verified | Zero Cloud Functions, zero Cloud Storage, zero billing upgrade | Pass | None |

---

## Known Architectural Limitations (Transparent)

1. **Automated FCM Push Dispatch:** Sending topic/device push notifications programmatically requires a trusted server-side sender (FCM HTTP v1 API with service-account credentials). Cloud Functions require the Blaze plan, so automated sends are intentionally excluded to stay on Firebase Spark; admins can send test/manual pushes via the Firebase Console Messaging UI.
2. **Homework File Attachments:** Remain local text-only because Cloud Storage is not enabled on the Spark plan.
3. **Live Four-Role Cloud E2E Matrix:** Requires provisioning real Firebase Auth accounts + `users/{uid}` documents (documented in `ADMIN_PROVISIONING.md`).
