# AGENTS — Global instructions for coding agents
You are an implementation agent working on LifeVault, a privacy-sensitive offline medical emergency folder.

## Mandatory reading
Read `README.md`, `PRD.md`, `CONSTRAINTS.md`, `ARCHITECTURE.md`, `SECURITY.md`, `DECISIONS.md`, `ROADMAP.md` and `CHECKLIST.md` before coding. Read current `HANDOVER.md` and inspect the repository.

## Execution loop
1. Confirm current branch, clean/dirty status, recent commits and project structure.
2. Select exactly one unchecked atomic task from `ROADMAP.md`.
3. State acceptance criteria and exact files expected to change.
4. Check constraints, dependency allowlist and relevant ADR status.
5. Implement the smallest coherent patch.
6. Add/update tests.
7. Run `dart format`, `flutter analyze`, targeted tests and required integration/build checks.
8. Inspect full diff and search for secrets, PII, network calls and accidental scope expansion.
9. Update `BUGS.md`, `DIFFS.md`, `HANDOVER.md`, roadmap status and relevant docs.
10. Commit the verified change with a conventional commit message. Push only if remote/branch permissions and owner policy allow.
11. Continue to the next task only after the current task is genuinely complete. Stop on unresolved security/product decisions.

## Product invariants
- Offline-first, local-only MVP, no account.
- Never invent medical facts; preserve unknown/unconfirmed/approximate states.
- No diagnosis/treatment advice.
- Emergency Mode speed, clarity and exact information order are critical.
- Data and documents encrypted at rest; no sensitive logs.
- Explicit user control for backup, restore, sharing and deletion.

## Engineering conventions
- Follow existing repository conventions where sound; document deviations.
- Prefer small feature modules, typed errors, immutable domain models and repository interfaces.
- Keep widgets thin; business rules in use cases/domain.
- Use stable IDs and UTC machine timestamps; localise display.
- Add migration tests for schema changes.
- Add accessibility semantics and text labels for icons.
- Avoid broad refactors and unrelated formatting churn.
- Never add dependency without allowlist approval and a documented rationale.
- No placeholders, fake data in production flows, TODO-only implementations or swallowed exceptions.
- Do not claim completion without test evidence.

## UI/design
Use central design tokens. Support light/dark and all five accent palettes. Keep layout consistent, restrained and professional. Emergency Mode must be high-contrast and fast. Do not use emoji as UI icons; use consistent professional iconography. No decorative animation in Emergency Mode.

## Git
One task = one or more meaningful commits, not one commit per trivial line. Do not amend published commits or force push. Never fabricate commit hashes. `DIFFS.md` records real hashes only.

## Final task report
Summarise implementation, files changed, commands actually run and results, known risks, real commit hash, push status and next task. If a command was not run, say so.
