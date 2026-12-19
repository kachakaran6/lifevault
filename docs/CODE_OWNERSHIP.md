# CODE OWNERSHIP — Protected path register
This register must be completed after inspecting the actual repository.

## Default protected areas
- Signing keys, key properties, Play credentials and secret files.
- Android package/application ID and release signing configuration.
- Encryption, key lifecycle, backup/restore and migration code.
- Database schema and migration history.
- CI/CD workflows and production release lanes.
- User data, generated backups and local database files.

## Change approval record
| Path/pattern | Owner | Allowed agent changes | Required reviewer | Notes |
|---|---|---|---|---|
| `lib/core/security/**` | Product owner/security reviewer | Only approved security roadmap tasks | Security reviewer | Protected |
| `lib/data/database/**` | Product owner/data reviewer | Approved schema/migration tasks | Data reviewer | Protected |
| `lib/data/backup/**` | Product owner/security reviewer | Approved backup ADR/task | Security reviewer | Protected |
| `android/**` signing/package config | Release owner | Explicitly approved release tasks | Release owner | Protected |
| `fastlane/**` | Release owner | Explicitly approved release tasks | Release owner | Protected |

Do not assume this table captures every protected path; inspect and extend it.
