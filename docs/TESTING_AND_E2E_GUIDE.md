# MeritNest — Testing Report & Four-Role Live Verification Guide

## 1. Automated Test Suite Summary

All automated tests live under `test/`:
- `access_policy_test.dart` — RBAC enforcement across all 4 roles, fee restriction, class-scoped homework/announcements.
- `classification_engine_test.dart` — Incomplete ≠ Bronze, missing criteria, unapproved policy, threshold ordering, weighting.
- `widget_test.dart` — Auth gate banner, Admin login/logout, Teacher fee restriction.
- `phase2a_test.dart` — Student CRUD/search/deactivate, duplicate prevention, Policy Editor validation & version history.
- `phase2b_test.dart` — Evaluation draft privacy, Teacher class restriction, invalid scores, weighted snapshot integrity, Student released-only view.
- `phase2c1_test.dart` — Attendance duplicate prevention & editing, Homework draft privacy, local text submission, Teacher review.
- `phase2c2_test.dart` — Results validation & Teacher restriction, Fees Admin-only & overpayment block, Announcements targeting & archiving.
- `phase3_firebase_test.dart` — Firebase config safeguard, all 10 model Firestore serialization round-trips, FCM payload routing & topics.
- `phase4_sqlite_test.dart` — Real SQLite FFI creation of all 12 tables, close/reopen durability across all modules, demo idempotency, schema upgrade.
- `phase5_sync_test.dart` — Config verification, demo-data sync exclusion, durable offline queue, conflict resolution, `v1 → v2` migration.
- `phase6_auth_sync_test.dart` — Automatic `AppController` enqueueing of real mutations while excluding demo records.

---

## 2. Controlled Four-Role Live Firebase Verification Procedure

Use **synthetic test accounts only** in Firebase project `meritnest-77d0b`:

1. **Provision Accounts** (see [ADMIN_PROVISIONING.md](../ADMIN_PROVISIONING.md)):
   - `adminHod` — full scope (`authorizedClassIds: []`).
   - `teacherFaculty` — `authorizedClassIds: ["cls-10a"]`.
   - `student` — register via app public **Register** tab, then set `selfStudentId: "STU-TEST-01"` in Console.
   - `parent` — `linkedStudentIds: ["STU-TEST-01"]`.
2. **Admin/HOD Checks:** Sign in → create `STU-TEST-01` → create policy v1 → add fee record → publish announcement → verify Firestore documents appear in Console.
3. **Teacher Checks:** Sign in → confirm only `cls-10a` records visible → verify Fee Records menu is hidden and direct access denied → mark attendance & submit evaluation (one Draft, one Released).
4. **Student Checks:** Sign in → verify Draft evaluation and Draft homework are hidden → submit local text homework → confirm read-only on Results/Attendance/Fees.
5. **Parent Checks:** Sign in → verify only `STU-TEST-01` records visible → confirm read-only access.
6. **Offline & Reconnect Check:** Enable Airplane Mode → create a real record → confirm `pendingSyncCount` increments in Settings → disable Airplane Mode → tap **Sync Now** → confirm uploaded to Firestore.
7. **Restart Persistence Check:** Force-stop app → reopen → confirm SQLite records remain present.

---

## 3. Private GitHub Repository Setup

```bash
git remote add origin https://github.com/<your-username>/MeritNest.git
git branch -M main
git push -u origin main
```

Verify the repository visibility is set to **Private** in GitHub Settings. Confirm `android/app/google-services.json`, `lib/firebase_options.dart`, and any keystore files are never pushed.

---

## 4. Play Store Submission Handover (Institute Account)

- **Package ID:** `com.meritnest.app`
- **Version:** `1.0.0+1`
- **Signing Required:** Replace debug signing in `android/app/build.gradle.kts` with the institute's private upload keystore (`android/key.properties`, gitignored) before uploading `app-release.aab` to Google Play Console.
