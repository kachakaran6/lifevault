# DEPENDENCIES — Approved package governance
## Rule
No package may be added, removed or upgraded without a task-specific rationale, compatibility check and approval recorded here and in `DECISIONS.md`.

## Approved dependencies (MVP)
All packages below are offline-capable, have no analytics/ads/trackers, and do not send medical data over the network.

| Package | Purpose | ADR | Telemetry/Network |
|---|---|---|---|
| `flutter_riverpod` | State management & DI | ADR-005 | None |
| `go_router` | Declarative routing & lock/onboarding guards | ADR-005 | None |
| `sqflite_sqlcipher` | AES-256 SQLCipher encrypted local SQLite | ADR-002 | None |
| `sqflite_common_ffi` (dev) | Host unit/migration tests for SQLite schema | ADR-002 | None (dev only) |
| `path` | Safe cross-platform file path manipulation | ADR-003 | None |
| `path_provider` | App-private directories (`getApplicationSupportDirectory`, `getTemporaryDirectory`) | ADR-003 | None |
| `flutter_secure_storage` | Android Keystore-backed key storage | ADR-004 | None |
| `cryptography` | AES-256-GCM encryption & PBKDF2-HMAC-SHA256 | ADR-003/004/006 | None |
| `crypto` | SHA-256 integrity hashing for backups | ADR-006 | None |
| `local_auth` | Optional biometric unlock with PIN fallback | ADR-004 | None |
| `uuid` | Stable random IDs (UUID v4) | PRD §10 | None |
| `intl` | Locale-aware date/number formatting | PRD §10 | None |
| `file_picker` | OS file picker for PDF/JPG/JPEG/PNG and backup import | PRD §Documents | None |
| `share_plus` | Explicit user-initiated export/share sheet | PRD §Documents/Backup | None |
| `url_launcher` | OS handoff for dialler (`tel:`), SMS (`sms:`), maps (`geo:`/`https://`) | PRD §Contacts/Hospitals | OS handoff only |
| `flutter_contacts` | Optional address-book import after explicit permission | PRD §Contacts | None |
| `pdfrx` or `syncfusion_flutter_pdfviewer` or `pdfx` | Local offline PDF preview (no remote upload) | PRD §Documents | None |
| `flutter_svg` | Render BrandKit SVG logos offline | BrandKit | None |
| `shared_preferences` | Non-sensitive UI prefs fallback? (Note: we store AppSettings in encrypted DB, so NOT needed unless strictly required) | — | Avoided |

## Hard restrictions
- No analytics, ads, trackers, remote medical OCR, cloud storage or sync SDK in MVP.
- No runtime Google Fonts HTTP download (use bundled/system fonts).
- No wildcard dependency versions in final lock.
- Commit `pubspec.lock` for reproducible application builds.
- Verify licenses and permissions before release.
