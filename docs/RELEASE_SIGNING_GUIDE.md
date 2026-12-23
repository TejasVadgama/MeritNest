# MeritNest — Android Release Signing Guide

**Package ID:** `com.meritnest.app`
**Version:** `1.0.0+1`

> **Important:** Current release builds use **debug signing** in `android/app/build.gradle.kts` (`signingConfigs.getByName("debug")`). A debug-signed APK/AAB is **NOT** accepted by Google Play Console. Never commit keystores or passwords to Git.

---

## 1. Generate the Institute Upload Keystore (Run Outside Repository or Keep Ignored)

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Store the `.jks` file securely in the institution's password manager/vault.

## 2. Create `android/key.properties` (Already Gitignored)

```properties
storePassword=<YOUR_STORE_PASSWORD>
keyPassword=<YOUR_KEY_PASSWORD>
keyAlias=upload
storeFile=<ABSOLUTE_PATH_TO_upload-keystore.jks>
```

Confirm `.gitignore` ignores `android/key.properties`, `*.jks`, and `*.keystore`.

## 3. Configure `android/app/build.gradle.kts`

Load `key.properties` before `android { ... }` and define a `release` signing config referencing the loaded properties, then switch `buildTypes.release.signingConfig` to `signingConfigs.getByName("release")`.

## 4. Build Signed Artifacts for Google Play

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` through the institute's Google Play Console developer account.
