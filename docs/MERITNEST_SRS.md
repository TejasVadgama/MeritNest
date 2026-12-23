# MeritNest — Software Requirements Specification (IEEE Style)

**Document Version:** 1.0 (Final Academic Submission)  
**Product Name:** MeritNest – Student Performance & Campus Management  
**Tagline:** *Every Student. Every Achievement. Every Step Forward.*  
**Target Platform:** Android (`com.meritnest.app`)  
**Backend:** Firebase (`meritnest-77d0b`, `asia-south1`, Spark Free Plan) + SQLite Local Persistence

> **Academic Note:** Illustrative Bronze/Silver/Gold thresholds discussed during faculty reviews are **not** hardcoded as approved institutional policy. Classification thresholds remain configurable and approval-gated by Admin/HOD.

---

## 1. Introduction

### 1.1 Purpose
MeritNest provides a unified mobile platform for educational institutions to manage students, attendance, homework, academic results, fee records, announcements, and—as its core differentiator—structured, policy-governed faculty evaluations with emoji-paired performance feedback and longitudinal performance history.

### 1.2 Scope
- **Roles:** Admin/HOD, Teacher/Faculty, Student, Parent.
- **Offline-First Architecture:** Local SQLite database (`meritnest_local.db`, schema v2) with a durable `sync_queue` syncing non-demo records to Cloud Firestore.
- **Out of Scope (Spark Free Plan):** Online payment gateway processing, cloud file attachments (Cloud Storage), and automated server-side Cloud Functions push dispatch.

---

## 2. System Architecture

```mermaid
flowchart TD
    UI["Flutter UI Layer (Material 3, Role-Aware Shell)"]
    CTRL["AppController & AppScope"]
    POLICY["AccessPolicy (RBAC) & ClassificationEngine"]
    SQLITE["Local Repositories + SQLite v2 (meritnest_local.db)"]
    SYNC["SyncEngine (sync_queue, Conflict Resolution, Demo Exclusion)"]
    FB["Firebase (Auth, Cloud Firestore asia-south1, FCM)"]

    UI --> CTRL
    CTRL --> POLICY
    CTRL --> SQLITE
    CTRL --> SYNC
    SYNC --> FB
    UI --> FB
```

---

## 3. Use-Case Overview

```mermaid
flowchart LR
    Admin["Admin / HOD"]
    Teacher["Teacher / Faculty"]
    Student["Student"]
    Parent["Parent"]

    UC1["Manage Students & Roles"]
    UC2["Configure & Approve Classification Policy"]
    UC3["Mark Attendance & Assign Homework"]
    UC4["Submit Faculty Evaluation & Emoji Feedback"]
    UC5["Manage Fee Records"]
    UC6["Publish Targeted Announcements"]
    UC7["Submit Homework & View Released Progress"]
    UC8["View Linked Child Records (Read-Only)"]

    Admin --> UC1
    Admin --> UC2
    Admin --> UC3
    Admin --> UC4
    Admin --> UC5
    Admin --> UC6
    Teacher --> UC3
    Teacher --> UC4
    Student --> UC7
    Parent --> UC8
```

---

## 4. Functional Requirements & Role-Permission Matrix

| Module / Capability | Admin / HOD | Teacher / Faculty | Student | Parent |
| :--- | :---: | :---: | :---: | :---: |
| Authentication (Email/Password) | Full | Full | Self-register & Login | Provisioned Login |
| Student Management | Create / Edit / Deactivate | View assigned only | View self only | View linked only |
| Classification Policy | Configure & Approve | Read only | None | None |
| Attendance | Full | Assigned classes | View self | View linked child |
| Homework | Full | Assigned classes | View published & Submit | View linked child |
| Academic Results | Full | Assigned classes | View self | View linked child |
| Fee Records | Full | **Denied** | View self | View linked child |
| Faculty Evaluations | Full | Assigned students | Released self only | Released & parent-visible only |
| Performance History | All | Assigned students | Released self only | Released linked child |
| Announcements | Create / Publish / Archive | Read matching | Read matching | Read matching |

### 4.1 Critical Business & Safety Rules
1. **No Self-Role Elevation:** Public registration always assigns `UserRole.student`; enforced in both `FirebaseAuthRepository` and `firestore.rules`.
2. **Incomplete ≠ Bronze:** Evaluations missing required criteria or marked draft always return `PerformanceTier.incomplete`.
3. **Approval-Gated Policy:** Completed evaluations under an unapproved policy return `PerformanceTier.unconfigured`.
4. **Historical Snapshot Integrity:** Updating policy versions never silently recalculates previously recorded evaluations.
5. **Demo Data Isolation:** Synthetic records (`isDemoData == true`) are never queued or uploaded to Cloud Firestore.
6. **Conflict Safety:** Timestamp-based `SyncEngine` never silently overwrites newer cloud records with older local values.

---

## 5. Data Model (SQLite v2 & Cloud Firestore)

| Collection / Table | Key Constraints / Relationships |
| :--- | :--- |
| `users` | `id` (Firebase UID), `role`, `authorizedClassIds`, `authorizedStudentIds`, `linkedStudentIds`, `selfStudentId` |
| `students` | `id`, `enrollment_number` (`UNIQUE`), `class_id`, `section`, `is_active`, guardian info |
| `attendance` | `id`, `student_id`, `class_id`, `date_key`, `duplicate_key` (`UNIQUE`), `status` |
| `homework` | `id`, `class_id`, `is_published`, `due_date`, `instructions` |
| `homework_submissions` | `id`, `homework_id` (`FK CASCADE`), `student_id`, `UNIQUE(homework_id, student_id)`, `status`, `submission_text` |
| `results` | `id`, `student_id`, `class_id`, `term`, `subject`, `marks_obtained`, `max_marks` |
| `fees` | `id`, `student_id`, `amount_due`, `amount_paid`, `due_date`, `status` |
| `evaluations` | `id`, `student_id`, `class_id`, `term`, `status`, `criteria_scores`, `emoji_feedback`, `applied_policy_version`, `recorded_tier` |
| `classification_policy` | `id = 'active'`, `policy_version`, `is_approved`, `criteria`, thresholds, weights |
| `classification_policy_history` | `policy_version` (`PRIMARY KEY`), immutable audit trail |
| `announcements` | `id`, `target_roles`, `target_class_ids`, `is_published`, `is_archived`, `is_pinned` |
| `sync_queue` (SQLite only) | `UNIQUE(collection_name, document_id)`, `attempts`, `last_error`, `updated_at` |

---

## 6. Non-Functional Requirements

- **Security:** Dual enforcement via Dart `AccessPolicy` and server-side deployed `firestore.rules` (default deny, no `allow read, write: if true`).
- **Reliability:** ACID SQLite writes + transaction-wrapped schema migrations (`v1 → v2`).
- **Responsiveness:** Material 3 adaptive shell (`NavigationBar` on mobile, `NavigationRail` on tablet), `SafeArea`, zero overflow verified on `1080×2424` emulator.
- **Branding:** Primary `#142B45`, Secondary `#0D9488`, Achievement `#F4B942`, Background `#F6F8FB`, Surface `#FFFFFF`.

---

## 7. Security Rules & Deployment

Deployed to `meritnest-77d0b` (`(default)` database) via:
```bash
firebase deploy --only firestore:rules,firestore:indexes --project meritnest-77d0b
```

---

## 8. Unresolved Institutional Decisions & Future Scope

- Final institutional Bronze/Silver/Gold threshold values and criterion weights (awaiting HOD/faculty sign-off).
- Approved zero-cost cloud attachment storage for homework files.
- Trusted backend service for automated FCM HTTP v1 push dispatch.
- Production release keystore configuration and Google Play Store listing via the institute developer account.
