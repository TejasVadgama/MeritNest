# MeritNest — Initial Admin / HOD Provisioning Guide

**Firebase Project:** `meritnest-77d0b`  
**Region:** `asia-south1` (Mumbai)  
**Plan:** Spark (Free)  
**Android Package:** `com.meritnest.app`

> **Security Rule:** Public self-registration in MeritNest **always** creates a least-privileged `student` account. Never place Firebase Admin SDK credentials or service-account private keys inside the Flutter application.

---

## Step 1 — Create the Initial Authentication Account

1. Open the **Firebase Console** → select project **`meritnest-77d0b`**.
2. Go to **Build → Authentication → Users**.
3. Click **Add user**.
4. Enter the institutional HOD/Admin email address and a strong temporary password.
5. Click **Add user** and copy the generated **User UID**.

## Step 2 — Create the Trusted Admin/HOD Profile in Cloud Firestore

1. Go to **Build → Firestore Database → Data**.
2. Open (or start) the **`users`** collection.
3. Click **Add document**.
4. Set **Document ID** to the exact **User UID** copied in Step 1.
5. Add the following fields:

| Field | Type | Value |
| :--- | :--- | :--- |
| `id` | `string` | `<paste the exact User UID>` |
| `displayName` | `string` | `<Admin / HOD full name>` |
| `email` | `string` | `<exact email from Step 1>` |
| `role` | `string` | `adminHod` |
| `authorizedClassIds` | `array` | `[]` |
| `authorizedStudentIds` | `array` | `[]` |
| `linkedStudentIds` | `array` | `[]` |
| `selfStudentId` | `null` | `null` |

6. Click **Save**.

## Step 3 — Verify Authorized Access

1. Sign in with the created email/password in MeritNest.
2. Confirm the app loads `role: adminHod` from `users/{uid}` and grants access to:
   - Student Management (create/edit/deactivate)
   - Classification Policy Editor (configure & approve thresholds)
   - Fee Records management
   - Announcements management (create/publish/archive)
3. Provision Teacher (`teacherFaculty` with `authorizedClassIds`) and Parent (`parent` with `linkedStudentIds`) profiles using the same trusted Console workflow.

---

## Firestore Rules & Indexes Deployment

```bash
firebase deploy --only firestore:rules,firestore:indexes --project meritnest-77d0b
```
