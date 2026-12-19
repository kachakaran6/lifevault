# CHECKLIST — Verification gates
Never tick a box unless the command/test was actually run and its result recorded.

## Every task
- [ ] Task maps to one roadmap ID and has clear acceptance criteria.
- [ ] Only permitted files changed.
- [ ] No unrelated changes or dependency drift.
- [ ] `dart format --output=none --set-exit-if-changed .`
- [ ] `flutter analyze`
- [ ] Relevant unit/widget tests pass.
- [ ] `git diff --check` passes.
- [ ] Full diff reviewed; no secrets, health data, identity data or debug prints.
- [ ] Error and loading states handled.
- [ ] Accessibility semantics and labels reviewed.
- [ ] Docs/roadmap/handover/bug ledger updated.
- [ ] Commit hash recorded only after real commit.

## Data and database
- [ ] Stable IDs and timestamps.
- [ ] Referential integrity and deletion policy tested.
- [ ] Migrations tested from every supported prior schema.
- [ ] Interrupted write/import does not corrupt existing records.
- [ ] Unknown/unconfirmed/approximate states persist correctly.
- [ ] Search/filter/sort work offline.

## Security
- [ ] DB encryption verified on device, not assumed.
- [ ] File encryption and integrity verified.
- [ ] Keys never stored in source/plaintext preferences.
- [ ] PIN rate limiting and biometric fallback/recovery tested.
- [ ] Sensitive logs, screenshots, clipboard and recents preview reviewed.
- [ ] No medical/identity data transmitted.
- [ ] No unapproved analytics/ads/network dependency.
- [ ] Delete-all includes DB, documents, staging and key material per approved design.

## Documents
- [ ] PDF/JPG/JPEG/PNG import.
- [ ] Unsupported type and size errors.
- [ ] Low-storage handling.
- [ ] File bytes survive app restart and device restart.
- [ ] Preview, rename, recategorise, export and delete.
- [ ] Staging cleanup on failure.
- [ ] Document date differs from import date.

## Backup/restore
- [ ] Encrypted archive includes DB and attachments.
- [ ] Wrong passphrase/corruption/version mismatch leaves current data untouched.
- [ ] Restore validates all records and file hashes before apply.
- [ ] Replace/merge impact clearly displayed.
- [ ] Backup compatibility and versioning documented.
- [ ] Passphrase not included in archive/logs.

## Emergency Mode
- [ ] One obvious action from Home.
- [ ] Multi-profile selection and direct profile entry.
- [ ] PRD order exact.
- [ ] Unknown/not provided and last-updated shown.
- [ ] “No known allergies” only when confirmed.
- [ ] High contrast, large text, icon+label, no unnecessary animation.
- [ ] Calls/maps are handoffs; no false success claim.
- [ ] Safety disclaimer visible.

## Offline and performance
- [ ] Airplane mode: all core local flows pass.
- [ ] Home and Emergency Mode under 2 seconds on supported mid-range test device with documented dataset.
- [ ] Low storage and low memory tested.
- [ ] App kill/relaunch and device restart persistence tested.
- [ ] No core network request.

## Release
- [ ] Version/build number incremented deliberately.
- [ ] Signing configuration validated without exposing secrets.
- [ ] Release build installed and smoke-tested.
- [ ] Fastlane lane run and output reviewed.
- [ ] Play Console upload only after explicit owner approval.
- [ ] Privacy policy/legal review and store declarations completed.
- [ ] Rollback/release notes prepared.
