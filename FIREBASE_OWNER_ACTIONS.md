# MeritNest — Firebase Owner Actions Checklist

**Firebase Project:** `meritnest-77d0b` (Region: `asia-south1`, Plan: **Spark Free**)
**Android Package:** `com.meritnest.app`
**Status:** Firestore rules & indexes are deployed. Live multi-account end-to-end tests require the project owner to create dedicated synthetic test accounts in Firebase Console (never share passwords in chat or commit them to Git).

---

## 1. Create Four Dedicated Test Accounts (Firebase Auth)

Open **Firebase Console → `meritnest-77d0b` → Authentication → Users → Add user**.
Use strong, unique passwords stored only in your private password manager.

1. **Principal / HOD** — copy its generated `<ADMIN_UID>`
2. **Teacher / Faculty** — copy its generated `<TEACHER_UID>`
3. **Parent / Guardian** — copy its generated `<PARENT_UID>`
4. **Student** — either create in Console or sign up from the MeritNest **Register** tab, then copy its `<STUDENT_UID>`

---

## 2. Create `users/{uid}` Profile Documents (Cloud Firestore)

Open **Firestore Database → Data → `users` → Start collection / Add document**.
The **Document ID MUST exactly match the Auth UID**.

### A. Principal / HOD (`users/<ADMIN_UID>`)
```json
{
  "id": "<ADMIN_UID>",
  "displayName": "Principal Test",
  "email": "<admin-email>",
  "role": "adminHod",
  "authorizedClassIds": [],
  "authorizedStudentIds": [],
  "linkedStudentIds": [],
  "linkedClassIds": [],
  "selfStudentId": null
}
```

### B. Official Student Record (`students/STU-TEST-001`)
Sign in as Principal/HOD in the app and create a synthetic student record (e.g., ID `STU-TEST-001`, Class ID `cls-10a`), **or** create it in Firestore under `students`.

### C. Teacher / Faculty (`users/<TEACHER_UID>`)
```json
{
  "id": "<TEACHER_UID>",
  "displayName": "Faculty Test",
  "email": "<teacher-email>",
  "role": "teacherFaculty",
  "authorizedClassIds": ["cls-10a"],
  "authorizedStudentIds": [],
  "linkedStudentIds": [],
  "linkedClassIds": [],
  "selfStudentId": null
}
```

### D. Student (`users/<STUDENT_UID>`)
After public registration (which sets `role: "student"`, `selfStudentId: null`, empty arrays), link the official student record as a trusted admin action:
```json
{
  "id": "<STUDENT_UID>",
  "displayName": "Student Test",
  "email": "<student-email>",
  "role": "student",
  "authorizedClassIds": [],
  "authorizedStudentIds": [],
  "linkedStudentIds": [],
  "linkedClassIds": ["cls-10a"],
  "selfStudentId": "STU-TEST-001"
}
```

### E. Parent / Guardian (`users/<PARENT_UID>`)
```json
{
  "id": "<PARENT_UID>",
  "displayName": "Parent Test",
  "email": "<parent-email>",
  "role": "parent",
  "authorizedClassIds": [],
  "authorizedStudentIds": [],
  "linkedStudentIds": ["STU-TEST-001"],
  "linkedClassIds": ["cls-10a"],
  "selfStudentId": null
}
```

---

## 3. Manual End-to-End Verification Pass

Run through these checks privately in the installed APK on a device or emulator:

1. **Principal/HOD:** Sign in → create a student, attendance, homework, result, fee record, and announcement → approve a classification policy → confirm documents appear in Firestore.
2. **Teacher:** Sign in → verify only `cls-10a` records load → mark attendance, publish homework, review submission, submit evaluation → confirm **Fees** module is hidden/blocked.
3. **Student:** Sign in → verify own profile, attendance, published homework (submit text answer), released evaluations, results, fees, and targeted announcements → confirm drafts are hidden.
4. **Parent:** Sign in → verify linked student (`STU-TEST-001`) read-only view across attendance, homework, results, released evaluations, fees, and announcements.
5. **Offline & Sync:** Turn off Wi-Fi/data → make an authorized edit → close & reopen app (SQLite persistence check) → restore connectivity → run sync in **Settings** → verify Firestore updates.
6. **FCM Test (Spark):** Firebase Console → **Messaging → New campaign → Notification** → send a test message to the app token or topic (`announcements`).

---

## 4. Cleanup / Security Hygiene

- Do **not** upgrade to Blaze or enable Cloud Functions / Cloud Storage unless approved by the institute.
- After testing, disable temporary test accounts under **Authentication → Users**.
- If official faculty-approved Bronze/Silver/Gold thresholds are finalized later, enter and approve them through the Principal/HOD **Classification Policy Editor** (never hardcode them).
