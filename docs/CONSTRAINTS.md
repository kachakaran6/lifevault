# CONSTRAINTS — Non-negotiable AI guardrails
The agent MUST read this file before every task. These are hard constraints, not suggestions.

## Never change without explicit owner approval
1. Android application ID `com.samyukt.lifefvault`, signing identity, release keystore configuration, Play Store ownership or package namespace.
2. Product boundaries: offline-first, local-only MVP, no mandatory account/login, no cloud database, no remote medical-data API.
3. Medical safety boundary: no diagnosis, treatment recommendation, prescription, dosage advice or medication start/stop suggestion.
4. Emergency Mode information order and safety notice.
5. Data model semantics, foreign-key relationships, deletion behaviour or migration history.
6. Encryption design, key lifecycle, backup format, passphrase handling or secure storage.
7. User privacy, permission timing, consent prompts or data export defaults.
8. Existing user data or migration compatibility.
9. Existing CI/release workflows, Fastlane lanes, signing setup or production environment secrets.
10. Any file listed in `CODE_OWNERSHIP.md` as protected.

## Never do
- Never add a backend, cloud sync, analytics, ad SDK, tracker or telemetry that can receive medical/identity data in MVP.
- Never send records, documents, filenames, phone numbers or identifiers to network services.
- Never log health data, identity numbers, secrets, backup passphrases or decrypted content.
- Never infer blood group, allergy status, diagnosis, medication, age or clinical fact.
- Never show “No known allergies” unless explicitly confirmed.
- Never label user records “verified” without a real, approved verification process.
- Never claim a call, SMS, map handoff, backup or restore succeeded unless the platform/result confirms it.
- Never store document bytes only as temporary picker URIs.
- Never store encryption keys or backup passphrases in source control, plaintext preferences or backup payload.
- Never use public/shared storage as the default document vault.
- Never silently delete, overwrite, migrate destructively or replace user data.
- Never weaken encryption, lockout, masking or app-switcher privacy to simplify implementation.
- Never request permissions at launch when they are not yet needed.
- Never add unapproved packages or upgrade broad dependency sets as collateral changes.
- Never rewrite entire files/modules when a focused patch is possible.
- Never use `git push --force`, reset shared history, amend published commits or delete tags without explicit approval.
- Never create empty/fake commits to hit a commit count.
- Never mark a checklist item passed without executing and recording the check.
- Never report tests/build/upload as successful based only on intention.
- Never expose secrets in logs, screenshots, CI output or documentation.

## Protected file policy
Create `CODE_OWNERSHIP.md` before implementation. Until repository inspection is complete, assume these paths are protected:
- `android/app/build.gradle*`, `android/build.gradle*`, `android/settings.gradle*`
- `android/key.properties`, keystore files, signing configs and Play credentials
- `fastlane/Appfile`, `fastlane/Matchfile`, `fastlane/Fastfile` (changes require release-owner review)
- `pubspec.lock` (dependency changes require approval)
- `lib/core/security/**`, `lib/data/database/**`, `lib/data/backup/**`
- database migrations and backup format version definitions
- CI workflows and production environment configuration
- all files containing credentials, signing material or personal data

A protected path can be modified only when the task explicitly requires it, the reason is written in `DECISIONS.md`, a reviewer is named, and relevant security/release tests pass.

## Safe implementation rules
- Inspect current code and git status first.
- Identify exact files to change and expected behaviour before editing.
- Keep changes task-scoped.
- Add/update tests with behaviour changes.
- Preserve backward compatibility or provide a tested migration.
- Run formatter, analyzer, targeted tests and relevant full checks.
- Review `git diff --check`, `git diff --stat` and full diff.
- Update documentation and commit ledger.
- Stop and ask the owner when requirements conflict or a security decision is unresolved.
