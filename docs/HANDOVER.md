# HANDOVER — Living project context
**Last updated:** 2026-12-19 (Phase 0 repository and toolchain inspection complete)  
**App ID:** `com.samyukt.lifefvault`

> **Note:** `LifeVault_BrandKit/README.md` references `com.samyukt.lifevault`, while `PRD.md`, `CONSTRAINTS.md`, and `ANTIGRAVITY_START_PROMPT.md` specify `com.samyukt.lifefvault` ("do not silently correct"). Proceeding with `com.samyukt.lifefvault` per PRD/CONSTRAINTS until owner instructs otherwise.

## Product
LifeVault is an offline-first medical emergency folder for India. No account, no backend and no cloud sync in MVP. See `PRD.md` for the full feature contract.

## Owner-selected technology
Flutter; Fastlane for Play Store version/build/upload workflow. Light and dark modes with five accent colours (Ocean/BrandKit default, Forest, Plum, Ember, Slate).

## Current implementation status
- [x] Repository inspected
- [x] Existing code and Git history inventoried (fresh repo: `docs/` and `LifeVault_BrandKit/` only, no commits yet)
- [x] Architecture and dependency ADRs drafted and recorded (`DECISIONS.md`, `DEPENDENCIES.md`)
- [ ] Encryption/key strategy verified on target physical device
- [ ] Database schema/migrations implemented
- [ ] MVP features implemented
- [ ] Backup/restore validated
- [ ] Offline/security test suite passed
- [ ] Play Store release candidate built
- [ ] Release owner approved upload

## Repository facts (observed 2026-12-19)
- Repo URL: `https://github.com/kachakaran6/lifevault.git` (remote `origin`)
- Default branch: `master` (unborn branch, no commits yet)
- Current branch: `master`
- Flutter/Dart versions: Flutter `3.44.8` (channel stable, rev `058e0af2c2`), Dart `3.12.2`
- Android SDK: `37.0.0` at `C:\Users\karan\AppData\Local\Android\sdk` (platforms 30–37.0 installed); OpenJDK `17.0.20.1+1` configured for Flutter; Java `22.0.2` on PATH
- Ruby / Fastlane: Ruby `3.3.12`, Fastlane `2.242.0`
- Connected test device: `I2011` (`3086027538000H5`), `android-arm64`, Android 13 (API 33)
- Android min/target SDK: planned `minSdk 24`, `targetSdk 36` (Flutter compatible)
- Existing architecture: none yet (documentation kit + `LifeVault_BrandKit/` only)
- Existing dependencies: none yet
- Existing tests: none yet
- Existing signing setup: none yet (release keystore must remain outside Git)
- Fastlane status: installed globally (`2.242.0`); `fastlane/` directory not yet created
- Last verified commit: none yet

## Accepted decisions
- ADR-001: Android-first Flutter scope (`com.samyukt.lifefvault`), portable domain/data layers.
- ADR-002: `sqflite_sqlcipher` for AES-256 encrypted SQLite with explicit SQL migrations and transactions.
- ADR-003: `cryptography` AES-256-GCM authenticated encryption for app-private document vault with staged import/cleanup.
- ADR-004: `flutter_secure_storage` (Android Keystore) for wrapping/DB/vault keys; PBKDF2-HMAC-SHA256 PIN verifier with rate limiting; `local_auth` biometric unlock with PIN fallback; `FLAG_SECURE` recents/screenshot privacy.
- ADR-005: `flutter_riverpod` (no codegen) + `go_router` for predictable state management and guarded routing.
- ADR-006: Versioned `LVBK` v1 encrypted backup archive (PBKDF2-HMAC-SHA256 + AES-256-GCM) with isolated staging validation before replace/merge.
- ADR-007: BrandKit-aligned semantic design tokens (`Human Warmth & Care`), Light/Dark/System modes, 5 accessible accent palettes, fixed high-contrast Emergency Mode.
- ADR-008: Fastlane Android lanes (`test`, `android_build`, `internal`, `closed`, `production`) with owner approval gates.

## Current task
- Roadmap ID: LV-001..LV-015
- Goal: Complete Phase 0 repository audit, toolchain inventory, and ADR baseline.
- Acceptance criteria: All observed facts recorded, ADRs documented, protected paths registered, baseline committed.
- Files allowed to change: `docs/*`, `.gitignore`
- Risks: Application ID spelling mismatch between PRD (`com.samyukt.lifefvault`) and BrandKit (`com.samyukt.lifevault`); owner should confirm before Play Store upload.
- Tests required: Toolchain verification (`flutter doctor -v`).

## Known blockers / owner approvals needed before production release
1. Confirm exact Play Store package ID spelling: `com.samyukt.lifefvault` (PRD) vs `com.samyukt.lifevault` (BrandKit).
2. Provide production release upload keystore and Play Console service account JSON (outside Git) when ready to publish.
3. Legal/privacy review (India DPDP Act, UIDAI/Aadhaar minimisation) before public Play Store launch.

## Last completed work
- Read all 26 documentation files in `docs/` and all BrandKit specifications in `LifeVault_BrandKit/`.
- Inventoried Flutter 3.44.8, Dart 3.12.2, Android SDK 37.0.0, Fastlane 2.242.0, and connected Android 13 device `I2011`.

## Next action
Scaffold Flutter project (`com.samyukt.lifefvault`), configure `.gitignore`, approve/install core dependencies, and build Phase 1 foundation & design system.
