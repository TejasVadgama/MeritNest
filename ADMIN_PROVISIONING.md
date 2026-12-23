# MeritNest — Four-Role Account Provisioning Guide

**Firebase Project:** `meritnest-77d0b` (`asia-south1`, Spark Free Plan)
**Android Package:** `com.meritnest.app`

> **Security Rule:** Public registration in MeritNest ALWAYS creates a least-privileged `student` account with `selfStudentId: null` and empty scope arrays. Users can never elevate their own roles or relationship scopes. Never embed Firebase Admin SDK credentials or weak default passwords in the app or documentation.

---

## Required Fields in `users/{uid}`

Every account requires a document in Cloud Firestore under `users/{firebaseUid}`:

| Field | Type | Principal / HOD | Teacher / Faculty | Student | Parent |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `id` | `string` | `<uid>` | `<uid>` | `<uid>` | `<uid>` |
| `displayName` | `string` | Full name | Full name | Full name | Full name |
| `email` | `string` | Auth email | Auth email | Auth email | Auth email |
| `role` | `string` | `adminHod` | `teacherFaculty` | `student` | `parent` |
| `authorizedClassIds` | `array<string>` | `[]` | `["cls-10a"]` | `[]` | `[]` |
| `authorizedStudentIds` | `array<string>` | `[]` | `[]` (or explicit IDs) | `[]` | `[]` |
| `linkedStudentIds` | `array<string>` | `[]` | `[]` | `[]` | `["STU-001"]` |
| `linkedClassIds` | `array<string>` | `[]` | `[]` | `["cls-10a"]` | `["cls-10a"]` |
| `selfStudentId` | `string \| null` | `null` | `null` | `"STU-001"` | `null` |

---

## Step-by-Step Provisioning

### 1. Initial Principal / HOD (`adminHod`)
1. Firebase Console → `meritnest-77d0b` → **Authentication → Users → Add user**.
2. Copy the generated **UID**.
3. **Firestore Database → Data → `users` → Add document** with Document ID = `<UID>` and `role: "adminHod"`.
4. Sign in via MeritNest to verify full institutional access.

### 2. Student Profile & Linking (`student`)
1. Student signs up using the public **Register** tab (creates `users/{uid}` with `role: "student"`, `selfStudentId: null`, all scope arrays empty).
2. Admin/HOD creates the official student record in **`students/{STU-ID}`** (e.g., `classId: "cls-10a"`).
3. In Firebase Console (trusted Admin action), update `users/{studentUid}`:
   - `selfStudentId: "STU-ID"`
   - `linkedClassIds: ["cls-10a"]`

### 3. Teacher / Faculty (`teacherFaculty`)
1. Create the Auth user in Firebase Console.
2. Create `users/{teacherUid}` with `role: "teacherFaculty"` and `authorizedClassIds: ["cls-10a", ...]` (never grant empty/unscoped fee access — teachers are always blocked from `fees`).

### 4. Parent / Guardian (`parent`)
1. Create the Auth user in Firebase Console.
2. Create `users/{parentUid}` with:
   - `role: "parent"`
   - `linkedStudentIds: ["STU-ID"]`
   - `linkedClassIds: ["cls-10a"]` (must match the linked student's class IDs for rule-safe homework & announcement reads)

### 5. Deactivating an Account
1. Disable the user in **Authentication → Users** (prevents future logins immediately).
2. For students, deactivate `students/{STU-ID}` (`isActive: false`) instead of deleting to preserve academic audit history.
