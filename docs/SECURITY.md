# SECURITY — Threat model and release requirements
## Assets
Medical profile data, allergies, medicines, conditions, identity documents, insurance policies, contact details, document files, encryption keys, app PIN verifier, backup archive and passphrase.

## Threats
Lost/stolen unlocked device; malicious app or filesystem access; accidental sharing/export; insecure temporary files; logs/screenshots/recent-app previews; weak PIN guessing; compromised dependencies; backup theft/corruption; interrupted writes; key invalidation; user confusion about stale or unverified facts.

## Required controls
- App-private storage and authenticated encryption at rest for DB and document bytes.
- Platform-backed key protection; documented recovery and invalidation handling.
- PIN rate limiting; biometric fallback; secure session/background timeout.
- No sensitive logs, analytics or crash payloads.
- Mask identity and policy numbers by default.
- Protect app switcher preview where possible.
- Staged import, atomic writes, integrity checks and cleanup.
- Explicit export/share and deletion confirmation.
- Encrypted versioned backups; validate before restore.
- Minimal permissions requested just in time.
- Dependency and permission audit before release.

## Security acceptance tests
Test DB/file contents at rest; wrong key/passphrase; tampered file/archive; interrupted import; app kill during transaction; failed restore leaves current data unchanged; no PII in logs; no unexpected network traffic; deletion removes data and key references; PIN brute-force throttling; biometric unavailable/revoked; app background screenshot behaviour.

## Incident handling
Stop release, preserve evidence without copying patient data, identify affected versions, rotate exposed credentials/keys where applicable, notify owner and follow applicable legal obligations. Never attach real medical records to bug reports.
