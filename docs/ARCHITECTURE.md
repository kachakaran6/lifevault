# ARCHITECTURE — LifeVault
## Architecture principles
Offline-first; local-by-default; no account; no backend in MVP; modular feature boundaries; encrypted data at rest; explicit user-controlled import/export; predictable migrations; testable domain logic.

## Runtime stack
- Flutter/Dart mobile app.
- Android-first release target. iOS only if separately approved and validated.
- Presentation: feature-oriented Flutter widgets and theme system.
- State management: choose one approved, consistent approach after repository inspection; record the decision. Do not mix multiple state frameworks.
- Local database: encrypted SQLite or equivalent with migrations and transactions.
- File vault: encrypted app-private files; database holds metadata and controlled references.
- Secrets/keys: Android Keystore-backed secure storage; iOS Keychain if supported.
- Device auth: platform biometric API with PIN fallback and recovery policy.
- Native handoffs: dialler, SMS app, maps app through OS intents/deep links.
- Release: Fastlane + Gradle + Play Console service account/credentials stored only in CI secrets/local secure environment.

## Suggested folder map
Adapt only after inspecting the existing repository. Do not force a destructive restructure.
```text
lib/
  app/                 # app bootstrap, routing, dependency composition
  core/
    config/            # app configuration, constants
    errors/            # typed failures and mapping
    security/          # encryption/key interfaces and policies
    storage/           # local paths, file vault abstractions
    theme/             # tokens, light/dark themes, 5 accent schemes
    utils/             # safe formatters, date/phone utilities
    widgets/           # shared accessible primitives
  data/
    database/          # DB, schema, migrations, DAOs
    repositories/      # repository implementations
    backup/            # encrypted backup and restore
    file_vault/        # encrypted file import/preview/export
  domain/
    entities/
    repositories/      # contracts
    use_cases/
  features/
    onboarding/
    home/
    people/
    medical/
    documents/
    emergency/
    contacts/
    doctors/
    hospitals/
    insurance/
    search/
    settings/
  l10n/
test/
  unit/
  widget/
  integration/
integration_test/
android/
fastlane/
docs/
```

## Layers and dependency direction
UI → application/use cases → domain contracts → data implementations → platform adapters. Domain must not import Flutter widgets or concrete database/plugin APIs. Features call use cases/repositories, not each other's database tables directly. Platform code is behind interfaces.

## Logical entities and relationships
See `PRD.md` §10. A person has many conditions, allergies, medications, events, documents and insurance policies. Contacts and doctors can be linked to multiple people through join entities. Hospitals are saved directory records. App settings are local device settings. Use stable IDs, timestamps, explicit cascade/restrict policies and migrations.

## Data invariants
- Every person-scoped record references a valid person.
- Cross-profile links are explicit.
- File metadata and file bytes are committed/removed consistently; use staged import and cleanup.
- Document date is distinct from importedAt.
- Unknown, not provided, approximate, unconfirmed and explicitly confirmed are distinct states.
- “No known allergies” is a user-confirmed state, not an empty list.
- Deletion impact is previewed and confirmed.
- Backup restore validates integrity and schema before applying.
- Backup format and DB schema have independent version numbers.

## Performance
Home and Emergency Mode target under 2 seconds on supported mid-range devices with normal datasets. Avoid loading document bytes for list screens. Use indexes for common local searches, pagination where needed and isolate expensive file/crypto operations from UI frames.

## Error handling
Use typed failures (validation, storage full, unsupported file, encryption/key unavailable, corrupt backup, wrong passphrase, migration failure, platform handoff unavailable). UI messages must be actionable and must not reveal sensitive internals.

## Observability
No health/identity data in logs or analytics. Development logs may include redacted event codes only. Crash reporting/analytics are excluded from MVP unless separately privacy-reviewed and approved.

## Architecture acceptance
Document actual choices in `DECISIONS.md`; validate encryption and offline behaviour on real devices; test migration and backup/restore; test airplane mode; ensure domain tests do not require network.
