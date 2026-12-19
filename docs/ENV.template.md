# ENV — Environment and secret inventory
This file documents names and purpose only. Never paste secret values here.

## MVP runtime
LifeVault MVP should not require API keys, cloud credentials or backend environment variables. Core features must work offline.

## Android release secrets (outside Git)
| Secret/config | Purpose | Storage | Never |
|---|---|---|---|
| Android upload keystore | Signs release app bundle | Secure local secret store / CI secret file | Commit to Git |
| Keystore password | Unlocks keystore | CI secret manager | Put in logs/docs |
| Key alias | Selects signing key | Non-secret config if policy permits | Confuse with password |
| Key password | Unlocks key alias | CI secret manager | Commit to Git |
| Play Console service-account JSON | Authenticates Fastlane upload | CI secret manager, restricted service account | Commit or print |
| `SUPPLY_JSON_KEY` / Fastlane credential path | Fastlane credential reference | CI secret configuration | Include JSON contents in repo |

## Safe configuration
- Add real secret files to `.gitignore`.
- Provide only placeholder variable names in `.env.example` or CI documentation.
- Rotate any secret accidentally committed; deleting it from the latest commit is not sufficient.
- Restrict Play Console service-account permissions to required app/track actions.
- Never store patient data or backup passphrases in environment variables.
