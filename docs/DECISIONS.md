# DECISIONS — Architecture Decision Records
Record the WHY, alternatives, consequences and evidence. Never rewrite history; supersede an ADR with a new entry.

## ADR-001 — Flutter and platform scope
- **Date / Status:** 2026-12-19 / Accepted (owner-autonomous MVP build)
- **Context:** PRD specifies offline-first Flutter mobile app; `com.samyukt.lifefvault` application ID. `LifeVault_BrandKit/README.md` lists `com.samyukt.lifevault`.
- **Decision:** Build Android-first with Flutter `3.44.8` / Dart `3.12.2`, application ID `com.samyukt.lifefvault` (exact PRD/CONSTRAINTS spelling), `minSdk = 24`, `targetSdk = 36`. Keep domain/data layers portable for future iOS enablement.
- **Why this option:** Follows `PRD.md` and `CONSTRAINTS.md` literally without silently changing the package name. Owner can confirm before Play Store creation.
- **Alternatives considered:** Changing to `com.samyukt.lifevault` (rejected without owner approval per CONSTRAINTS #1).
- **Security/privacy impact:** Android Keystore, `FLAG_SECURE`, app-private storage fully supported on API 24+.
- **Owner/reviewer:** Product owner review pending before Play Store release.

## ADR-002 — Local database and encryption
- **Date / Status:** 2026-12-19 / Accepted (verify on `I2011` device)
- **Context:** Structured medical records must be encrypted at rest in app-private storage with transactions, indexes, foreign keys, and schema migrations.
- **Decision:** Use `sqflite_sqlcipher` (SQLCipher-backed AES-256 encrypted SQLite) with `PRAGMA foreign_keys = ON`, versioned SQL migrations (`schemaVersion = 1`), and explicit transaction helper. Database file lives in app-private `getDatabasesPath()` as `lifevault.db`.
- **Why this option:** Mature, battle-tested SQLCipher integration on Android, zero build-runner codegen complexity, straightforward SQL migrations and unit testing via `sqflite_common_ffi` on host tests.
- **Alternatives considered:** `drift` + `sqlcipher_flutter_libs` (more boilerplate/codegen overhead), plain `sqflite` (rejected: not encrypted at rest).
- **Security/privacy impact:** Random 256-bit DB key stored only in Android Keystore via `flutter_secure_storage`. Raw DB file on disk is unreadable without the key.
- **Migration/compatibility impact:** Every schema change increments `kSchemaVersion` and adds an idempotent migration step plus test.

## ADR-003 — Document encryption
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** Imported PDF, JPG, JPEG, and PNG documents (max 15 MB per file) must be encrypted at rest in app-private storage and never stored only as temporary URIs.
- **Decision:** Encrypt document bytes using `cryptography` package (`AesGcm.with256bits()`) with a random 96-bit nonce per file and 128-bit authentication tag. Container format: `[magic "LVF1": 4 bytes][version 0x01: 1 byte][nonce: 12 bytes][ciphertext][mac: 16 bytes]`. Associated data (AAD) binds `documentId` + format version. Files are stored under `<appSupportDir>/vault/<uuid>.lvf`. Imports write to `<appSupportDir>/staging/` first, verify decryption/integrity, atomically move to `vault/`, then commit metadata in DB transaction. Cleanup runs on failure and app startup.
- **Why this option:** Authenticated encryption detects tampering; per-file nonce prevents reuse; UUID filenames avoid leaking medical document titles on disk; pure Dart `cryptography` works reliably in both unit tests and Android release builds.
- **Security/privacy impact:** Zero plaintext bytes persisted in `vault/`. Temporary preview files (if ever needed for native share/export) are written to cache and deleted promptly.

## ADR-004 — Key management and app lock
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** Keys must live in platform secure storage; app lock is optional with PIN + optional biometric fallback and rate limiting.
- **Decision:**
  - `flutter_secure_storage` (Android Keystore-backed) holds `db_key_v1`, `vault_key_v1`, `pin_hash_v1`, `pin_salt_v1`, `pin_failed_attempts`, `pin_lockout_until`.
  - Optional app lock uses a 4–6 digit PIN derived via PBKDF2-HMAC-SHA256 (100,000 iterations, random 16-byte salt).
  - Rate limiting: after 5 failed attempts, progressive lockout (30s, 2m, 5m, 15m).
  - Optional biometric unlock via `local_auth` — biometrics are never the sole recovery path; PIN is always required as fallback.
  - Background lock timeout configurable (Immediate, 1 min, 5 min, 15 min; default 1 min when lock enabled).
  - Recent-app preview / screenshot protection via `FLAG_SECURE` in `MainActivity.kt` (enabled by default when app lock is on; toggleable in Settings).
  - **Recovery policy:** Because LifeVault is offline-only with no server account, forgetting the PIN cannot be reset remotely; users are clearly warned before enabling PIN and encouraged to keep encrypted backups. Delete-all wipes DB, vault, staging, and all secure storage keys.

## ADR-005 — State management and navigation
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** Need a single, consistent, testable state management and routing stack.
- **Decision:** Use `flutter_riverpod` (without codegen) for dependency injection and reactive state management, and `go_router` for declarative routing with guards for onboarding and app lock.
- **Why this option:** Clean separation of layers (UI → controllers/use cases → repositories → data), easy provider overrides in tests, robust redirect guards for lock/onboarding.

## ADR-006 — Backup container
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** MVP requires user-controlled encrypted backup and restore covering both DB records and document attachments.
- **Decision:** Custom versioned `LVBK` v1 container:
  - Bytes `[0..3]`: magic `LVBK`
  - Byte `[4]`: format version `0x01`
  - Bytes `[5..8]`: big-endian uint32 header length
  - Header JSON (UTF-8): `formatVersion`, `schemaVersion`, `createdAt`, `kdf` (`PBKDF2-HMAC-SHA256`), `iterations` (`120000`), `saltB64` (32 bytes), `nonceB64` (12 bytes), `recordCounts`, `attachmentCount`
  - Encrypted payload: AES-256-GCM encrypted JSON envelope (with header JSON as AAD) containing serialized DB tables and base64-encoded attachment bytes with per-file SHA-256 digests.
  - File extension: `.lvbackup`. Exported via system file picker / share intent.
  - Restore validates magic, version, header, decrypts in memory/staging, verifies SHA-256 of every attachment, validates foreign keys, shows impact preview (Replace vs Merge), and applies transactionally only after explicit confirmation. Any error leaves existing data completely untouched.
  - Passphrase is NEVER stored in the archive, preferences, or logs.

## ADR-007 — Theme architecture
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** Light and Dark modes + 5 accent palettes, incorporating `LifeVault_BrandKit` (`Human Warmth & Care`).
- **Decision:** Central semantic `AppTokens` and `AppAccentPalette` definitions supporting System / Light / Dark brightness modes and 5 accents:
  1. `ocean` — Primary Navy `#0F4C81` / Primary Blue `#2D7DD2` (BrandKit default)
  2. `forest` — `#166534` / `#15803D`
  3. `plum` — `#6B21A8` / `#7E22CE`
  4. `ember` — `#9A3412` / `#C2410C`
  5. `slate` — `#334155` / `#475569`
  - Typography follows BrandKit hierarchy with local system sans-serif fallback (no runtime Google Fonts HTTP requests to preserve offline/privacy guarantees).
  - Emergency Mode uses fixed high-contrast semantic red/dark/light tokens independent of selected accent, no decorative animation, and mandatory text labels alongside icons.

## ADR-008 — Fastlane and Play publishing
- **Date / Status:** 2026-12-19 / Accepted
- **Context:** Fastlane `2.242.0` is installed; Play Store upload must require explicit owner approval.
- **Decision:** Provide `fastlane/Appfile` and `fastlane/Fastfile` with `test`, `android_build`, `internal`, `closed`, and `production` lanes. Signing properties (`android/key.properties`, `*.jks`, `*.keystore`) and service account JSON are `.gitignore`d and never committed. Upload lanes enforce an explicit approval guard environment variable (`LIFEVault_RELEASE_APPROVED=true`).
