# HANDOVER — Living project context
**Last updated:** 2026-12-20 (MVP implemented, tested, built & installed on `I2011`)  
**App ID:** `com.samyukt.lifefvault`

> **Owner decision needed before Play Store upload:** `LifeVault_BrandKit/README.md` references `com.samyukt.lifevault`, while `PRD.md`, `CONSTRAINTS.md`, and `ANTIGRAVITY_START_PROMPT.md` specify `com.samyukt.lifefvault` ("do not silently correct"). The app currently uses `com.samyukt.lifefvault`.

## Product
LifeVault is an offline-first medical emergency folder for India. No account, no backend and no cloud sync in MVP. See `PRD.md` for the full feature contract.

## Current implementation status
- [x] Repository inspected
- [x] Existing code and Git history inventoried
- [x] Architecture and dependency ADRs accepted (`DECISIONS.md`, `DEPENDENCIES.md`)
- [x] Encryption/key strategy implemented (`KeyManager`, `VaultCrypto` AES-256-GCM, `LocalDatabase` SQLCipher)
- [x] Database schema/migrations implemented (`schema.dart` v1, FK cascade, search indexes)
- [x] MVP features implemented (onboarding, profiles, medical summary, encrypted document vault, contacts, doctors, hospitals, insurance, Emergency Mode 1→10 order, offline search, PIN/biometric lock, encrypted `.lvbackup` backup/restore, Light/Dark + 5 accent themes, delete-all)
- [x] Backup/restore validated in automated tests (round-trip, wrong passphrase, tamper rejection, replace/merge)
- [x] `flutter analyze` (0 issues) and `flutter test` (19/19 passed)
- [x] Release APK built (`build/app/outputs/flutter-apk/app-release.apk`, 72.2 MB) and installed on `I2011` (Android 13, API 33)
- [ ] Production release keystore configured (outside Git) & signed AAB built
- [ ] Play Store upload (requires explicit owner approval)

## Repository facts (observed)
- Repo URL: `https://github.com/kachakaran6/lifevault.git` (remote `origin`)
- Current branch: `master`
- Flutter/Dart versions: Flutter `3.44.8` (stable), Dart `3.12.2`
- Android SDK: `37.0.0`, `minSdk 24`, `targetSdk 36`, `compileSdk 36`
- Fastlane: `2.242.0` installed globally; `fastlane/Appfile` and `fastlane/Fastfile` created with `LIFEVAULT_RELEASE_APPROVED=true` upload gate
- Last verified feature commit: `2dbbb75` (local, not pushed)

## Owner approvals remaining before public Play Store launch
1. Confirm exact package ID spelling: `com.samyukt.lifefvault` (PRD) vs `com.samyukt.lifevault` (BrandKit).
2. Configure production upload keystore (`android/key.properties`, outside Git) and Play Console service account JSON (`SUPPLY_JSON_KEY`).
3. Complete manual airplane-mode, biometric, and camera/file-picker walkthrough on `I2011` and legal/privacy review (India DPDP Act, UIDAI/Aadhaar minimisation).
4. Explicitly approve pushing commits to `origin` and any Fastlane Play upload.
