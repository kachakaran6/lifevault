# ROADMAP — Atomic implementation plan (180 real work items)
One item at a time. A task is complete only when acceptance criteria, tests, docs and review pass. Commit count is an outcome of meaningful work, not a target to game. Some tasks may share a commit when genuinely inseparable; never create empty commits.

Status: `[ ]` Not started · `[~]` In progress · `[x]` verified complete · `[!]` blocked

## Phase 0 — Repository and decisions (001–015)
- [ ] LV-001 Inspect repository, branches, status and recent history.
- [ ] LV-002 Inventory Flutter/Dart/Gradle/Android SDK versions.
- [ ] LV-003 Inventory existing packages and compare with allowlist.
- [ ] LV-004 Map current source folders and entry points.
- [ ] LV-005 Record baseline build/analyzer/test results.
- [ ] LV-006 Confirm Android-first/iOS scope with owner.
- [ ] LV-007 Accept ADR-001 platform scope.
- [ ] LV-008 Compare encrypted DB candidates and maintenance status.
- [ ] LV-009 Prototype encrypted DB and verify on target device.
- [ ] LV-010 Accept ADR-002 DB encryption.
- [ ] LV-011 Define file encryption and staging lifecycle.
- [ ] LV-012 Accept ADR-003 file encryption.
- [ ] LV-013 Define secure key, PIN, biometric and recovery policy.
- [ ] LV-014 Accept ADR-004 key management.
- [ ] LV-015 Approve architecture, state management and routing ADRs.

## Phase 1 — Foundation and design system (016–035)
- [ ] LV-016 Establish app bootstrap and environment config.
- [ ] LV-017 Define typed error/result conventions.
- [ ] LV-018 Establish dependency injection/composition root.
- [ ] LV-019 Establish navigation and route guards.
- [ ] LV-020 Establish app lifecycle/background handling.
- [ ] LV-021 Add semantic spacing and sizing tokens.
- [ ] LV-022 Add typography scale and font fallback.
- [ ] LV-023 Add semantic colour roles.
- [ ] LV-024 Build light theme baseline.
- [ ] LV-025 Build dark theme baseline.
- [ ] LV-026 Add accent palette 1.
- [ ] LV-027 Add accent palette 2.
- [ ] LV-028 Add accent palette 3.
- [ ] LV-029 Add accent palette 4.
- [ ] LV-030 Add accent palette 5.
- [ ] LV-031 Add persisted theme/accent settings.
- [ ] LV-032 Add accessible contrast tests.
- [ ] LV-033 Build shared buttons, fields and cards.
- [ ] LV-034 Build empty/loading/error states.
- [ ] LV-035 Add accessibility and responsive layout smoke tests.

## Phase 2 — Secure local foundation (036–060)
- [ ] LV-036 Define schema version and migration framework.
- [ ] LV-037 Implement encrypted DB adapter.
- [ ] LV-038 Add key creation and secure storage.
- [ ] LV-039 Add key availability and recovery errors.
- [ ] LV-040 Add DB transaction helper.
- [ ] LV-041 Implement PersonProfile schema.
- [ ] LV-042 Implement MedicalCondition schema.
- [ ] LV-043 Implement Allergy schema and confirmation state.
- [ ] LV-044 Implement Medication schema.
- [ ] LV-045 Implement MedicalEvent schema.
- [ ] LV-046 Implement Document metadata schema.
- [ ] LV-047 Implement EmergencyContact and link schemas.
- [ ] LV-048 Implement Doctor and profile link schemas.
- [ ] LV-049 Implement Hospital schema.
- [ ] LV-050 Implement InsurancePolicy schema.
- [ ] LV-051 Implement AppSettings schema.
- [ ] LV-052 Add indexes and query plans for local search.
- [ ] LV-053 Add repository contracts.
- [ ] LV-054 Add repository implementations.
- [ ] LV-055 Add migration tests.
- [ ] LV-056 Add relationship integrity tests.
- [ ] LV-057 Add deterministic date/phone validation.
- [ ] LV-058 Implement encrypted file vault interface.
- [ ] LV-059 Implement staged file import and cleanup.
- [ ] LV-060 Verify encrypted DB/files on physical device.

## Phase 3 — Onboarding and profiles (061–075)
- [ ] LV-061 Build welcome screen.
- [ ] LV-062 Explain local-only storage and data-loss risk.
- [ ] LV-063 Add create-first-profile action.
- [ ] LV-064 Add import-backup entry point (disabled safely until ready).
- [ ] LV-065 Add privacy explainer.
- [ ] LV-066 Add permission request policy and tests.
- [ ] LV-067 Build profile creation form.
- [ ] LV-068 Add DOB/approximate age handling.
- [ ] LV-069 Add blood group unknown/not-tested state.
- [ ] LV-070 Add optional profile photo local storage.
- [ ] LV-071 Build profile list and selection.
- [ ] LV-072 Build profile detail and update timestamps.
- [ ] LV-073 Build edit/archive flow.
- [ ] LV-074 Build deletion impact preview and confirmation.
- [ ] LV-075 Add profile unit/widget/integration tests.

## Phase 4 — Medical records (076–095)
- [ ] LV-076 Build medical summary overview.
- [ ] LV-077 Add condition create/edit/status transitions.
- [ ] LV-078 Add allergy create/edit and confirmation state.
- [ ] LV-079 Add “No known allergies” explicit confirmation flow.
- [ ] LV-080 Add medication create/edit fields.
- [ ] LV-081 Add medication active/inactive history.
- [ ] LV-082 Add surgery/procedure records.
- [ ] LV-083 Add ongoing treatment records.
- [ ] LV-084 Add other important/emergency notes.
- [ ] LV-085 Add approximate/unconfirmed markers.
- [ ] LV-086 Add per-entry updated timestamps.
- [ ] LV-087 Add doctor association for conditions/events.
- [ ] LV-088 Add linked report association.
- [ ] LV-089 Add medical record sorting/filtering.
- [ ] LV-090 Add medical record empty/error states.
- [ ] LV-091 Add validation and safe form persistence.
- [ ] LV-092 Add medical record repository tests.
- [ ] LV-093 Add medical record widget tests.
- [ ] LV-094 Audit UI for medical advice/diagnostic language.
- [ ] LV-095 Verify all medical records work in airplane mode.

## Phase 5 — Document vault (096–110)
- [ ] LV-096 Define supported file types and size limit.
- [ ] LV-097 Build document picker flow.
- [ ] LV-098 Validate type, size and storage before import.
- [ ] LV-099 Encrypt and persist PDF bytes.
- [ ] LV-100 Encrypt and persist JPG/JPEG/PNG bytes.
- [ ] LV-101 Build document metadata form.
- [ ] LV-102 Build document list and category filters.
- [ ] LV-103 Add person filter and date sorting.
- [ ] LV-104 Build secure PDF preview.
- [ ] LV-105 Build image preview.
- [ ] LV-106 Add rename and recategorise.
- [ ] LV-107 Add explicit export/share flow.
- [ ] LV-108 Add deletion and encrypted-file cleanup.
- [ ] LV-109 Add low-storage and import-failure tests.
- [ ] LV-110 Verify document persistence after restart.

## Phase 6 — Contacts, doctors, hospitals, insurance (111–130)
- [ ] LV-111 Build manual emergency contact form.
- [ ] LV-112 Add alternate number/address/notes.
- [ ] LV-113 Add priority ordering.
- [ ] LV-114 Add multi-profile contact links.
- [ ] LV-115 Add optional address-book picker permission flow.
- [ ] LV-116 Add tap-to-call handoff with number visible.
- [ ] LV-117 Add tap-to-message handoff.
- [ ] LV-118 Build doctor CRUD.
- [ ] LV-119 Add doctor-to-profile links and primary flag.
- [ ] LV-120 Add doctor call/map handoff.
- [ ] LV-121 Build hospital CRUD.
- [ ] LV-122 Add facilities/notes/last-verified date.
- [ ] LV-123 Add hospital call/map handoff.
- [ ] LV-124 Add offline saved-hospital directory.
- [ ] LV-125 Build insurance policy form.
- [ ] LV-126 Add multiple policies per profile.
- [ ] LV-127 Add masked policy number display.
- [ ] LV-128 Attach insurance document.
- [ ] LV-129 Add expiry/last-verified presentation.
- [ ] LV-130 Add contacts/providers/insurance integration tests.

## Phase 7 — Emergency Mode and search (131–145)
- [ ] LV-131 Build prominent Home Emergency Mode entry.
- [ ] LV-132 Add multi-profile emergency selection.
- [ ] LV-133 Add direct profile-to-emergency route.
- [ ] LV-134 Implement emergency summary data projection.
- [ ] LV-135 Render identity and freshness first.
- [ ] LV-136 Render blood group and unknown state.
- [ ] LV-137 Render allergies and confirmation semantics.
- [ ] LV-138 Render conditions, medications and treatment.
- [ ] LV-139 Render contacts and primary doctor actions.
- [ ] LV-140 Render insurance and document shortcuts.
- [ ] LV-141 Render saved hospitals and map handoff.
- [ ] LV-142 Add medical safety disclaimer.
- [ ] LV-143 Add high-contrast/accessibility emergency layout.
- [ ] LV-144 Add global offline local search.
- [ ] LV-145 Run emergency usability and performance checks.

## Phase 8 — App lock, backup, restore and settings (146–165)
- [ ] LV-146 Accept backup format ADR.
- [ ] LV-147 Implement PIN setup and secure verifier.
- [ ] LV-148 Add PIN rate limiting.
- [ ] LV-149 Add biometric unlock and PIN fallback.
- [ ] LV-150 Add lock lifecycle and background timeout.
- [ ] LV-151 Protect recent-app preview where supported.
- [ ] LV-152 Implement versioned backup manifest.
- [ ] LV-153 Implement encrypted backup archive.
- [ ] LV-154 Export through system file picker.
- [ ] LV-155 Add backup status/date/size.
- [ ] LV-156 Implement backup validation.
- [ ] LV-157 Implement restore staging and integrity checks.
- [ ] LV-158 Add replace/merge confirmation.
- [ ] LV-159 Add rollback-safe restore apply.
- [ ] LV-160 Test wrong passphrase and corrupt backup.
- [ ] LV-161 Test cross-version backup compatibility.
- [ ] LV-162 Build settings and storage usage.
- [ ] LV-163 Build privacy and disclaimer settings.
- [ ] LV-164 Build delete-all local data flow.
- [ ] LV-165 Test deletion and key lifecycle end-to-end.

## Phase 9 — QA, Fastlane and release (166–180)
- [ ] LV-166 Add full airplane-mode integration suite.
- [ ] LV-167 Add app kill/restart/device restart tests.
- [ ] LV-168 Add low-memory/low-storage test coverage.
- [ ] LV-169 Benchmark Home and Emergency Mode under 2s.
- [ ] LV-170 Run full analyzer/unit/widget/integration suite.
- [ ] LV-171 Audit dependencies and license/security posture.
- [ ] LV-172 Audit permissions, network access and data leakage.
- [ ] LV-173 Configure Android application ID and SDK targets.
- [ ] LV-174 Configure secure release signing without committing keys.
- [ ] LV-175 Configure Fastlane validation/build lanes.
- [ ] LV-176 Configure Fastlane Play upload lane with approval gate.
- [ ] LV-177 Build and install signed release candidate.
- [ ] LV-178 Complete store listing/privacy/legal/release checklist.
- [ ] LV-179 Perform final owner acceptance and release review.
- [ ] LV-180 Tag approved release, document evidence and hand over.

## Completion policy
Do not mark the whole roadmap complete merely because all code compiles. Every PRD acceptance criterion, security gate, offline test and release gate must pass. Phase 2/3 work remains out of MVP unless separately authorised.
