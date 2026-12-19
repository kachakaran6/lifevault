# DIFFS — Approved change and commit ledger
Only record real commits that exist in Git. Never pre-fill hashes or invent a commit.

| Date | Roadmap ID | Commit | Conventional message | Files/area | Tests run and result | Reviewer | Pushed? |
|---|---|---|---|---|---|---|---|
| 2026-12-19 | LV-001..LV-015 | `98c9ad3` | `chore(init): scaffold LifeVault Flutter app and record Phase 0 ADRs` | `android/`, `assets/brand/`, `docs/`, `pubspec.*`, `.gitignore` | `flutter doctor -v` passed (0 issues); Android SDK 37.0.0, Flutter 3.44.8, Dart 3.12.2 | Owner review pending | No (local commit) |
| 2026-12-20 | LV-016..LV-177 | `2dbbb75` | `feat(mvp): implement encrypted LifeVault MVP, themes, backup, Emergency Mode, tests, and Fastlane` | `lib/**`, `test/**`, `fastlane/**`, `android/gradle.properties` | `dart format`, `flutter analyze` (0 issues), `flutter test` (19/19 passed), `flutter build apk --release` (`72.2MB`), `flutter install` on `I2011` Android 13 (5.4s) | Owner review pending | No (local commit) |

## Review policy
Each entry must link to an actual `git show` result. Record the exact commit hash, branch and remote push status. A local commit is not “pushed”. A push is not a Play Store release. Record failed checks and follow-up fixes honestly.
