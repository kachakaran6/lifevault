# FLOW — Data and interaction flows
## Core local data flow
```mermaid
flowchart TD
  U[User] --> UI[Flutter UI]
  UI --> UC[Feature use case]
  UC --> R[Repository contract]
  R --> DB[Encrypted local database]
  R --> FV[Encrypted app-private file vault]
  DB --> KS[Platform secure key storage]
  FV --> KS
  UI --> OS[OS handoff: dialler / SMS / maps / file picker]
  OS --> UI
  NET[Internet] -. not required for MVP core .-> UI
```

## Profile write
User input → form validation → use case → transaction → encrypted DB → updated state → UI. On failure, retain input, show safe actionable error and do not partially persist related records.

## Document import
User action → request picker permission/context → select supported file → validate type/size/free space → copy to private staging area → encrypt and authenticate → atomically move into vault → save metadata in DB transaction → verify readable → show completion. On any failure, remove staging artefacts and preserve existing data. Never rely only on temporary picker URI.

## Emergency Mode
Home action → choose profile if needed → load critical summary in required PRD order → render unknown/unconfirmed/last-updated states → user taps call/document/insurance/map action → OS handoff. App must not claim external action succeeded. No remote fetch.

## Encrypted backup
Explicit user action → explain sensitivity → choose passphrase/recovery method → snapshot consistent DB + attachments → encrypt/authenticate archive → write via system file picker → verify output → show timestamp/size. Do not persist passphrase in archive or logs.

## Restore
Select archive → validate header/version/size → request passphrase → authenticate/decrypt into isolated staging → verify schema, relationships and file hashes → show replace/merge impact → explicit confirmation → transactional apply → post-restore integrity check. Any error leaves current data untouched.

## App lock
Launch/resume → evaluate lock policy → biometric or PIN → rate-limit failed PIN attempts → unlock session. Define background timeout and recent-app preview privacy. Recovery must be documented; never make biometrics the only route.

## Data deletion
User selects profile/all data → calculate affected records/files → display impact → require explicit confirmation → transactional DB deletion + secure best-effort file cleanup → verify no dangling records → report outcome. Full deletion must include database, vault files, staging files and local key material according to the approved crypto-erasure design.

## Network policy
MVP core operations have no network dependency. No medical data leaves the device. Calls, SMS and maps are user-initiated OS handoffs and are not app backend calls.
