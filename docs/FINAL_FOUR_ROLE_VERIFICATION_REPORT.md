# MeritNest — Final Four-Role Verification Report

**Date:** 2026-12-23
**Project:** MeritNest — Student Performance & Campus Management
**Android Package:** `com.meritnest.app`
**Firebase Project:** `meritnest-77d0b` (`asia-south1`, **Spark Free Plan**)
**Local Database:** SQLite (schema v2, 12 tables + `sync_queue`)

---

## 1. Automated Verification Summary

| Check | Command | Result |
| :--- | :--- | :--- |
| Static analysis | `flutter analyze` | **Pass** — `No issues found! (ran in 7.5s)` |
| Automated unit & widget tests | `flutter test` | **Pass** — `67 / 67 passed` (includes new `test/final_four_role_test.dart`) |
| Android Debug APK | `flutter build apk --debug` | **Pass** — Built `build\app\outputs\flutter-apk\app-debug.apk` in `42.7s` |
| Emulator install & launch | `adb install` + `am start` on `emulator-5554` | **Pass** — Installed and launched `com.meritnest.app/.MainActivity` |
| Firestore Rules & Indexes | Previously deployed to `meritnest-77d0b` | **Pass** — Deployed rules mirror `AccessPolicy` |

---

## 2. Role & Profile Contract Audit

Internal role values verified across `UserRole`, `AppUser`, `AccessPolicy`, `FirestoreMappers`, and `firestore.rules`:

| Display Name | Internal Value (`role`) | Match Confirmed |
| :--- | :--- | :--- |
| Principal / HOD | `adminHod` | Pass (`final_four_role_test.dart`) |
| Teacher / Faculty | `teacherFaculty` | Pass (`final_four_role_test.dart`) |
| Student | `student` | Pass (`final_four_role_test.dart`) |
| Parent / Guardian | `parent` | Pass (`final_four_role_test.dart`) |

Whitelisted `users/{uid}` fields verified exact match in `FirestoreMappers.userToMap` and `firestore.rules`:
`id`, `displayName`, `email`, `role`, `authorizedClassIds`, `authorizedStudentIds`, `linkedStudentIds`, `linkedClassIds`, `selfStudentId`.

### Minor Audit Observation (Non-Blocking)
- In `firestore.rules`, `evaluations` update checks `teacherOwnsStudent(resource.data.studentId, resource.data.classId)` and preserves immutable `studentId` and `classId`. It does not additionally require `resource.data.evaluatorUserId == request.auth.uid`, meaning another teacher assigned to the **same** class can update that evaluation record. This was left unchanged to avoid modifying deployed rules without a local Firebase Rules Emulator run.

---

## 3. Role-by-Requirement Verification Matrix

> **Evidence Key:**
> - **Pass (Auto):** Verified by automated unit/widget/policy/SQLite tests (`flutter test`, 67/67).
> - **Pass (Emulator):** Verified on `emulator-5554` with live app install.
> - **Blocked:** Requires real Firebase Auth accounts & `users/{uid}` documents provisioned by the project owner (see [FIREBASE_OWNER_ACTIONS.md](../FIREBASE_OWNER_ACTIONS.md)).
> - **Not supported (Spark):** Intentionally omitted to stay on Firebase Spark Free Plan.

| Requirement | Principal / HOD (`adminHod`) | Teacher / Faculty (`teacherFaculty`) | Student (`student`) | Parent / Guardian (`parent`) |
| :--- | :--- | :--- | :--- | :--- |
| Unified production Auth UI (no demo bypass) | Pass (Emulator / Auto) | Pass (Emulator / Auto) | Pass (Emulator / Auto) | Pass (Emulator / Auto) |
| Student-only public registration (`selfStudentId: null`) | N/A | N/A | Pass (Rules & Auto) | N/A |
| Live Firebase Auth login & session restore | Blocked | Blocked | Blocked | Blocked |
| Student Management CRUD & deactivation | Pass (Auto) | Blocked / Denied (Auto) | View own only (Auto) | View linked only (Auto) |
| Classification Policy Editor & version history | Pass (Auto) | Read history only (Rules) | Denied (Auto) | Denied (Auto) |
| Attendance marking / viewing | Pass (Auto) | Assigned class (Auto) | Own read-only (Auto) | Linked read-only (Auto) |
| Homework creation & publication | Pass (Auto) | Assigned class (Auto) | Published class only (Auto) | Published class only (Auto) |
| Homework text submissions & review | Pass (Auto) | Review assigned class (Auto) | Submit own only (Auto) | Read-only (Auto) |
| Academic Results (bounds validated) | Pass (Auto) | Assigned class (Auto) | Own read-only (Auto) | Linked read-only (Auto) |
| Fee Records (no fake online payments) | Pass (Auto) | **Denied** (Auto & Rules) | Own read-only (Auto) | Linked read-only (Auto) |
| Faculty Evaluations & emoji feedback | Pass (Auto) | Assigned class (Auto) | Released only (Auto) | Released & visible only (Auto) |
| Announcements (role + class targeting) | Pass (Auto) | Targeted only (Auto) | Targeted only (Auto) | Targeted only (Auto) |
| Live Firestore multi-account CRUD | Blocked | Blocked | Blocked | Blocked |
| SQLite offline persistence & restart | Pass (Auto & prior Emulator proof) | Pass (Auto) | Pass (Auto) | Pass (Auto) |
| Bidirectional SyncEngine (demo excluded, conflict check) | Pass (Auto) | Pass (Auto) | Pass (Auto) | Pass (Auto) |
| Live online → offline → reconnect cloud sync | Blocked | Blocked | Blocked | Blocked |
| FCM token registration & payload handling | Pass (Code) | Pass (Code) | Pass (Code) | Pass (Code) |
| Automated server-side push dispatch | Not supported (Spark) | Not supported (Spark) | Not supported (Spark) | Not supported (Spark) |
| Cloud Storage file attachments | Not supported (Spark) | Not supported (Spark) | Not supported (Spark) | Not supported (Spark) |

---

## 4. Remaining Owner Actions

1. Provision the four synthetic test accounts and `users/{uid}` documents in Firebase Console following [FIREBASE_OWNER_ACTIONS.md](../FIREBASE_OWNER_ACTIONS.md).
2. Run the live four-role E2E pass (including offline → reconnect sync and manual FCM Console notification test).
3. Enter and approve official Bronze/Silver/Gold thresholds through the Principal/HOD **Classification Policy Editor** once finalized by faculty.
4. Configure release signing (`android/key.properties` + upload keystore) when preparing the final Play Store submission.
5. Push the local Git repository to a private GitHub repository when ready.
