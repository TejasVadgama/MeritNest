# MeritNest — API & Backend Integration Specification

**Approved Backend:** Firebase Flutter SDKs (Project `meritnest-77d0b`, region `asia-south1`, Spark Free Plan) + SQLite local persistence (`meritnest_local.db`, schema v2).
No separate Node.js/Express REST server is used.

---

## 1. Backend Architecture

| Layer | Implementation | Responsibility |
| :--- | :--- | :--- |
| Initialization | `lib/data/firebase/firebase_bootstrap.dart` | Single idempotent `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` with recoverable error state |
| Authentication | `lib/data/firebase/firebase_auth_repository.dart` | Email/password sign-in, student-only registration, password reset, `users/{uid}` lookup, logout |
| Serialization | `lib/data/firebase/firestore_mappers.dart` | Shared `toMap()` / `fromMap()` mappers for SQLite JSON & Cloud Firestore |
| Cloud Repositories | `lib/data/firebase/firestore_repositories.dart` | Typed async CRUD enforced by `AccessPolicy` + server `firestore.rules` |
| Local Database | `lib/data/sqlite/meritnest_database.dart` & `sqlite_local_store.dart` | Durable ACID SQLite storage (12 tables + `sync_queue`, schema v2) |
| Synchronization | `lib/data/sync/sync_engine.dart` | Durable queue, retry tracking, timestamp conflict check, demo exclusion |
| Push Notifications | `lib/data/firebase/fcm_notification_service.dart` | Permission request, `register()` / `onRegistered`, role/class topic sync, payload routing |

---

## 2. Authentication & Profile Flow

1. User signs in via `AuthScreen` (`Sign In` / `Register` / `Reset`).
2. Firebase Auth validates credentials and returns a `UserCredential` with `uid`.
3. `FirebaseAuthRepository.loadUserProfile(uid)` fetches `users/{uid}` from Cloud Firestore.
4. Public registration **always** writes `role: 'student'` with empty privilege arrays.
5. `AppController` routes the user to their role-specific shell & dashboard (`adminHod` → Principal/HOD, `teacherFaculty` → Teacher, `student` → Student, `parent` → Parent).
6. Local Demo Workspace / role-picker bypass is **removed** from the production `AuthScreen`.

---

## 3. Firestore Collection Matrix

| Collection | Create / Update Authority | Read Scope |
| :--- | :--- | :--- |
| `users` | Admin/HOD (or self `student` create without privilege arrays) | Admin/HOD or self |
| `students` | Admin/HOD only (client delete disabled) | Admin, assigned Teacher, self Student, linked Parent |
| `attendance` | Admin/HOD, assigned Teacher | Admin, assigned Teacher, self Student, linked Parent |
| `homework` | Admin/HOD, assigned Teacher (`classId` immutable on update) | Admin, assigned Teacher (`authorizedClassIds`), published homework in `linkedClassIds` only for Student/Parent |
| `homework_submissions` | Own Student (`status == 'submitted'`, empty/unchanged `feedback`), Admin/assigned Teacher (review/feedback; `studentId`/`homeworkId`/`classId` immutable) | Admin, assigned Teacher (`authorizedClassIds`), own Student, linked Parent |
| `results` | Admin/HOD, assigned Teacher (`0 <= marks <= maxMarks`; `studentId`/`classId` immutable on update) | Admin, assigned Teacher, self Student, linked Parent |
| `fees` | Admin/HOD only (`0 <= paid <= due`) | Admin, own Student, linked Parent (**Teacher denied**) |
| `evaluations` | Admin/HOD, assigned Teacher (`evaluatorUserId == request.auth.uid`; original evaluator required on update; `studentId`/`classId` immutable)* | Admin, assigned Teacher, released self Student, released `visibleToParent` Parent |
| `classification_policy` | Admin/HOD only | All signed-in |
| `classification_policy_history` | Admin/HOD create only (immutable) | Admin, Teacher |
| `announcements` | Admin/HOD only | Admin, published non-archived matching **both** `targetRoles` and `targetClassIds` (`authorizedClassIds` / `linkedClassIds`) |

*\*Local `firestore.rules` updated for strict `evaluatorUserId` ownership; not yet re-deployed to `meritnest-77d0b`.*

---

## 4. SQLite ↔ Firestore Synchronization

- Every real (`isDemoData == false`) mutation in `AppController` writes immediately to SQLite **and** enqueues into `sync_queue`.
- Synthetic demo fixtures (`isDemoData == true`) are strictly rejected from `sync_queue`.
- `SyncEngine.flushQueue()` checks remote `updatedAt`: newer cloud records are preserved (`MergeDecision.applyCloud`).
- Failed uploads remain in `sync_queue` with incremented `attempts` and recorded `last_error`.
- **Sync Limitation:** Live two-device conflict E2E verification requires provisioned Firebase test accounts (see `ADMIN_PROVISIONING.md`).

---

## 5. Free-Plan (Spark) Boundaries

- **Included:** Firebase Auth (Email/Password), Cloud Firestore `(default)` in `asia-south1`, FCM Android client registration & topics.
- **Excluded (Require Blaze or External Service):** Automated server-side FCM HTTP v1 dispatch (Cloud Functions), Cloud Storage file attachments, online payment processing.
