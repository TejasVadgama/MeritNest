# MeritNest — Student Performance & Campus Management

> *Every Student. Every Achievement. Every Step Forward.*

MeritNest is a cross-platform Flutter educational application (Android initial target) combining cohesive campus management with structured, policy-driven student evaluation, emoji-paired feedback, configurable Bronze/Silver/Gold classifications, offline-first SQLite persistence, and Firebase cloud integration (Spark free plan).

---

## Core Modules

- **Authentication & Role-Based Access:** Firebase Email/Password sign-in, student-only public registration, password reset, logout, and persistent offline SQLite session support.
- **Student Management:** Directory, search (name/roll/ID), class/section/active filters, validated create/edit forms, full profile view, guardian linking, and safe deactivation (no permanent deletion).
- **Attendance Management:** Batch class marking, editing, date/class filters, summary counts, and SQLite/logic duplicate prevention.
- **Homework Management:** Create/edit/publish/draft coursework, local text-based student submissions, teacher review & feedback, and draft privacy enforcement.
- **Academic Results:** Subject/term marks entry, strict `0..maxMarks` validation, multi-facet filtering, average score summary (no invented grading scales).
- **Fee Record Management:** Admin-only fee ledger management (`Paid`, `Partial`, `Pending`, `Overdue`), summaries, filters, and strict teacher access denial (no fake online payments).
- **Faculty Evaluation & Classification Policy:** Structured rubric + emoji-based feedback (always paired with readable text), Draft/Submit workflows, Admin/HOD Policy Editor with version history, explicit approval gating, and strict safeguard ensuring **incomplete evaluations never default to Bronze**.
- **Performance History:** Longitudinal period-grouped timeline with category breakdown bars, recorded `Policy vX` snapshots, and faculty comments.
- **Announcements & Notifications:** Role/class-targeted notices, pinning, draft/archived privacy, and FCM push registration/topic routing.

---

## Architecture

Feature-First Clean Architecture under `lib/`:
- `lib/app/` — Root `MeritNestApp`, `AppController`, `AppScope`, cloud extensions.
- `lib/core/` — Theme tokens (`#142B45`, `#0D9488`, `#F4B942`, `#F6F8FB`, `#FFFFFF`), reusable widgets, `AccessPolicy` (RBAC), `ClassificationEngine`.
- `lib/domain/` — Pure Dart immutable models, enums, and repository interfaces.
- `lib/data/` — SQLite persistence (`meritnest_database.dart`, `sqlite_local_store.dart`), `sync_engine.dart`, local demo data, and Firebase adapters (`firebase_bootstrap.dart`, `firebase_auth_repository.dart`, `firestore_mappers.dart`, `firestore_repositories.dart`, `fcm_notification_service.dart`).
- `lib/features/` — Role-scoped UI modules.

---

## Prerequisites & Setup

- Flutter `3.47.5` (stable) / Dart `3.13.4`
- Android SDK `37.0.0` (target/compile via Flutter defaults), JDK 17/21
- Firebase CLI (optional, for deploying Firestore rules & indexes)

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Firebase Configuration (Spark Free Plan)
- **Project ID:** `meritnest-77d0b`
- **Android Package:** `com.meritnest.app`
- **Firestore Location:** `asia-south1` (Mumbai)
- Private config files (`android/app/google-services.json`, `lib/firebase_options.dart`, `android/key.properties`, `*.jks`) are excluded via `.gitignore` and must **never** be committed.
- Deploy Firestore rules and indexes:
  ```bash
  firebase deploy --only firestore:rules,firestore:indexes --project meritnest-77d0b
  ```
- See [ADMIN_PROVISIONING.md](ADMIN_PROVISIONING.md) for creating the first Admin/HOD account safely.

---

## Builds

```bash
flutter build apk --release
flutter build appbundle --release
```

> **Signing Note:** `android/app/build.gradle.kts` currently uses debug signing for `release` builds until the institute supplies its private upload keystore (`android/key.properties`).

---

## Documentation

- [ARCHITECTURE.md](ARCHITECTURE.md) — Folder structure, RBAC matrix, and classification engine spec.
- [docs/MERITNEST_SRS.md](docs/MERITNEST_SRS.md) — IEEE-style Software Requirements Specification with diagrams.
- [docs/TESTING_AND_E2E_GUIDE.md](docs/TESTING_AND_E2E_GUIDE.md) — Automated test summary & 4-role manual live Firebase test procedure.
- [docs/API_AND_BACKEND_INTEGRATION.md](docs/API_AND_BACKEND_INTEGRATION.md) — Firebase SDK, Auth flow, Firestore collections, SyncEngine & Spark boundaries.
- [docs/RELEASE_SIGNING_GUIDE.md](docs/RELEASE_SIGNING_GUIDE.md) — Institute upload keystore & Google Play signing guide.
- [ACCEPTANCE_AUDIT.md](ACCEPTANCE_AUDIT.md) — Requirement-by-requirement acceptance matrix.
- [ADMIN_PROVISIONING.md](ADMIN_PROVISIONING.md) — Trusted initial Admin/HOD provisioning steps.

---

## Known Limitations

- **Firebase Spark Plan:** Automated FCM push dispatch requires a trusted server-side sender (FCM HTTP v1 API); Cloud Functions require the Blaze plan, so automated sends are excluded.
- **Homework File Uploads:** Local text submissions only (Cloud Storage is not enabled on Spark).
- **Online Fee Payments:** Intentionally excluded; MeritNest provides verified fee record management only.
- **Institutional Policy Thresholds:** Bronze/Silver/Gold thresholds remain unconfigured until explicitly entered and approved by an authorized Admin/HOD.
