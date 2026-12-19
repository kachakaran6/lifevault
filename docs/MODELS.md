# MODELS — AI model and subsystem provenance
Track which model/agent contributed to each subsystem for auditability. Do not claim model identity unless it is known from the actual session/tool.

| Subsystem / task | Agent/model | Date | Prompt/task ID | Files changed | Human reviewer | Tests/evidence |
|---|---|---|---|---|---|---|
| Documentation kit | ChatGPT (GPT-6) | 2026-12-19 | Initial LifeVault kit | docs | Owner review pending | Generated docs; app not built |

## Rules
- Record actual model label where available; otherwise use “unknown”.
- Model attribution is not a quality guarantee.
- Record human review and test evidence separately.
- Never list fictional Claude/GPT model versions or assign work retrospectively without evidence.
| LifeVault MVP implementation, tests, Android build & Fastlane | Gemini Helium (Antigravity) | 2026-12-20 | LV-001..LV-177 | `lib/**`, `test/**`, `android/**`, `fastlane/**`, `docs/*` | Owner review pending | `flutter analyze` (0 issues), `flutter test` (19/19 passed), `flutter build apk --release` (72.2MB), installed on `I2011` |
