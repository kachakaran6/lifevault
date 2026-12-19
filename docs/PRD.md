# LifeVault Product Requirements Document
**Version:** 1.0 | **Date:** 19 December 2026  
**Product:** LifeVault — Offline Medical Emergency Folder  
**Application ID:** `com.samyukt.lifefvault`

> This file is the working transcription of the supplied PRD. If any discrepancy exists, compare against the original uploaded document and preserve the original requirement. Do not invent missing requirements.

## Product promise
Keep essential medical information, documents and emergency contacts organised on one device, ready to access during an emergency—even without internet.

## Product overview and boundaries
LifeVault is an offline-first personal and family medical emergency folder. It stores user-provided information locally and makes it easier to find and communicate during stressful situations. It does not diagnose, prescribe, recommend treatment, replace a doctor, operate as a hospital system or provide emergency dispatch.

### Goals
- Organise people, medical profiles, documents, contacts, doctors, hospitals and insurance details.
- Provide a prominent, fast Emergency Mode.
- Support multiple profiles for family members and other authorised people.
- Keep all core record-keeping and retrieval available offline.
- Require no account, login or cloud backend in MVP.
- Make data freshness visible through last-updated dates and clear labels.

### Non-goals
No online consultation, diagnosis, treatment or prescription; ambulance dispatch; mandatory account; cloud sync; automatic access to another person's device/data; live hospital discovery, traffic or navigation offline; or automatic report interpretation in MVP.

## Users and roles
- Primary user/organiser: maintains local records.
- Family member/dependent: has a profile maintained by the organiser where authorised.
- Friend/neighbour/other contact: may be an emergency contact or a person whose details the user is authorised to maintain.
- Emergency helper: uses the device owner's Emergency Mode to view the selected person's summary.
There are no online account roles. Remind users to obtain permission or lawful authority before adding another adult's records. Guardian authority is required for children's/dependants' records.

## Information architecture
- Home: Emergency Mode, profile selection, add profile, quick links, preparedness reminders.
- People/Profiles: create, view, edit, archive/delete.
- Medical Profile: conditions, allergies, medicines, surgeries, ongoing treatment, notes.
- Documents: import, categorise, preview, rename, export and delete.
- Emergency Contacts: manual entry, optional address-book import after permission, priority, call/message handoff.
- Doctors: clinician and clinic details, primary doctor links, call/map handoff.
- Hospitals: saved healthcare facilities, address, phone, facilities, notes, optional coordinates, last checked.
- Insurance: policies, covered members, dates, helplines and attached policy documents.
- Settings & Backup: app lock, encrypted backup/restore, storage, language/accessibility, deletion and privacy.

## Functional requirements

### First launch
- Show welcome/onboarding; no registration or login.
- Explain local-only storage, no automatic cross-device sync and possible data loss on uninstall/device loss/reset without backup.
- Offer Create first profile, Import backup (if available), Learn about privacy.
- Explain optional PIN/biometric trade-offs.
- Request contacts, camera, location or file permissions only when a feature needs them.

### Person profiles
- Required: full name.
- Optional: photo, DOB/approximate age, gender, blood group (including unknown/not tested), height/weight with updated date, address/area, relationship/notes, primary doctor.
- Create/view/edit/archive/delete; selectable from Home and Emergency Mode.
- Show Unknown / Not provided explicitly; never infer facts.
- Profile-specific updated timestamp.
- Before deletion, explain linked records/files affected and require confirmation.

### Medical summary
- Conditions: name, status (current/past/suspected/resolved), diagnosis date, notes, optional doctor.
- Allergies: substance, reaction, severity, notes; “No known allergies” only after explicit user confirmation.
- Medications: name, strength, dose, route, frequency, purpose, start/end dates, prescriber, notes, active/inactive.
- Surgeries/procedures and history: procedure, date, hospital/doctor, notes, linked report.
- Ongoing treatment: treatment, doctor, start date, schedule/notes, related documents.
- Other important notes: mobility and communication needs, etc.
- Entries can be edited or marked inactive/resolved without losing history.
- Show updated dates; support unconfirmed/approximate flags.
- Never recommend dosage or starting/stopping medication.

### Medical document vault
- Categories: Reports, Imaging, Prescriptions, Hospital records, Vaccination, Identity, Insurance, Other.
- Import through OS file picker or supported share/import flow.
- Support PDF, JPG, JPEG, PNG where technically feasible; define and test size limits.
- Metadata: title, category, person, document date (optional), notes, import date and file type.
- Preview, rename, recategorise, export/download and delete.
- Store bytes in app-private local storage, not only a temporary URI.
- Never silently upload. Explain unsupported type/size/storage failures without damaging existing records.
- Distinguish document date from import date.

### Emergency contacts
- Name, relationship/type, primary and alternate phone, address/area, notes, priority.
- Manual entry; optional address-book selection only after permission.
- Link to one or more profiles or household.
- Show number as text and provide call/message handoff.
- Never claim a call/message succeeded; return control to dialler/messaging app.

### Doctors and hospitals
- Doctors: name, specialty, clinic/hospital, phones, address, notes, linked people, primary doctor flag; call and map handoff.
- Hospitals: name, address, phone, emergency phone, area, facilities, notes, optional coordinates, user-entered labels and last-verified date.
- Saved directory works offline. Do not show live distance, traffic, bed availability, emergency department status or live route offline.
- Never claim a doctor is available/on duty unless user-entered.

### Insurance
- Provider, policyholder, policy number, covered members, coverage amount, start/expiry dates, TPA, cashless/claim helplines, notes.
- Multiple policies per person; attach policy PDF/card image.
- Show expiry and last verified date.
- Never guarantee network status or claim acceptance.

### Search
Offline search across people, document titles/categories, doctors, hospitals and emergency contacts. Filter documents by person/category; sort by document date and import date. No server dependency.

## Emergency Mode
- One obvious action from Home; no internet/login/remote verification.
- If multiple profiles, select person clearly; profile-origin entry opens that person directly.
- Display in this order:
  1. Name, photo if available, age/DOB, profile last-updated date.
  2. Blood group, marked user-entered/unknown if unconfirmed.
  3. Critical allergies/reactions.
  4. Important medical conditions.
  5. Current medications and user-entered instructions.
  6. Critical notes, major surgery and ongoing treatment.
  7. Primary doctor and emergency contacts with call actions.
  8. Insurance provider, helplines and policy shortcut.
  9. Important documents, latest reports/prescriptions.
  10. Saved hospitals and directions handoff.
- Actions: call primary emergency contact, doctor, saved hospital/helpline; open document; view insurance; hand off saved hospital to maps; share/export selected summary only after explicit user action.
- High contrast, large readable text, clear labels; avoid unnecessary animation, onboarding prompts, ads, pop-ups and decoration.
- Keep critical facts visible without scrolling where practical. Show Unknown/Not provided and last-updated date. Icons always have text labels. Persistent return path to normal view.
- Display notice that data is user-provided and should be confirmed where possible.

## Offline and storage
- Profiles, medical records, documents, contacts, doctors, hospitals, Emergency Mode, search and insurance all work offline.
- Calls/SMS require device/network support; maps handoff may need internet. Show saved phone/address fallback.
- All structured records and document bytes in app-private local storage.
- Use encrypted SQLite or equivalent. Use transactions for important writes.
- No sensitive values in plaintext logs, analytics, crash reports or debug output.
- No public/shared document storage by default.
- Explain device-specific storage and backup responsibility.
- MVP must provide user-controlled encrypted backup/export and restore/import or treat it as a launch blocker.
- Backup includes DB and attachments; require passphrase or platform-backed encryption with recovery design. Never put passphrase in unprotected backup.
- Show backup date, size and completion. Validate before merge/replace; warn before overwrite. Losing device plus backup/passphrase may make data unrecoverable.

## Security, privacy and medical safety
- No account/login, but local protection is mandatory.
- App-private storage and encryption at rest for DB and files where supported.
- Optional app PIN and device biometric unlock; biometrics cannot be sole recovery.
- Keys in Android Keystore / iOS Keychain or equivalent.
- Mask identity numbers in lists/previews; reveal only on deliberate action.
- Protect recent-apps preview where platform permits; clear temporary decrypted files and clipboard where feasible.
- No third-party advertising/trackers receiving health or identity data.
- Confirmed Delete all local data action.
- No background precise location. Request only if future feature needs it and explain.
- Do not claim profiles are verified without a defined process.
- No covert tracking/access.
- User-provided medical facts are not clinically verified. Do not diagnose or recommend treatment. Do not imply readiness score measures health, survival, safety or medical risk.
- Legal/privacy review before public release for applicable Indian data protection and identity-document requirements, including DPDP framework and UIDAI/Aadhaar requirements where applicable. Minimise Aadhaar/PAN collection; never require them for core use.

## Logical data model
- `PersonProfile`: id, name, photoPath, DOB/age, gender, bloodGroup, address, relationship, createdAt, updatedAt.
- `MedicalCondition`: id, personId, name, status, diagnosedDate, notes, updatedAt.
- `Allergy`: id, personId, substance, reaction, severity, notes, confirmedStatus.
- `Medication`: id, personId, name, strength, dose, route, frequency, startDate, endDate, status, prescriber, notes.
- `MedicalEvent`: id, personId, eventType, title, eventDate, provider, notes, linkedDocumentIds.
- `Document`: id, personId, title, category, localFilePath/blobId, mimeType, size, documentDate, importedAt, notes.
- `EmergencyContact`: id, name, relationshipType, phone, alternatePhone, address, notes, priority.
- `ProfileContactLink`: personId, contactId, isPrimary, priority.
- `Doctor`: id, name, specialty, clinic, phone, alternatePhone, address, notes.
- `ProfileDoctorLink`: personId, doctorId, isPrimary.
- `Hospital`: id, name, address, phone, emergencyPhone, facilities, coordinates, notes, lastVerifiedAt.
- `InsurancePolicy`: id, personId, provider, policyholder, policyNumber, coverage, startDate, expiryDate, TPA, helplines, documentId.
- `AppSettings`: appLockEnabled, offlineCacheSettings, theme, language, lastBackupAt.
Use stable IDs, createdAt/updatedAt, predictable relationship deletion, locale-aware date display and international phone validation. Soft archive only where needed; support permanent deletion.

## UX and non-functional requirements
- Home: Emergency Mode above fold, saved people, add person, quick links, incomplete/stale reminders, calm local-storage indicator.
- Profile: name/age/blood group, emergency preview, Medical Summary/Documents/Contacts/Doctors/Insurance/History sections, separate edit and emergency actions, updated timestamp.
- Documents: person/category filters, title/category/date/type, preview/actions, separate document/import dates, storage usage and low-storage warning.
- Settings: app lock, encrypted backup/restore, storage, language/accessibility, deletion, privacy/disclaimer.
- Performance target: Home and Emergency Mode under 2 seconds on supported mid-range devices with normal local datasets.
- Accessibility: readable sizes, contrast, screen-reader labels, large touch targets, text with icons.
- Compatibility: define supported OS/devices; test low storage/memory.
- Durability: test termination during writes/imports.
- Localisation-ready: English first; structure supports Hindi and Gujarati.
- No core function requires network.

## Error cases
No internet; no profile; unknown blood group/allergies; “No known allergies” only if confirmed; unsupported/oversized file; low storage; uninstall/device loss; corrupt backup/wrong passphrase; failed call; missing maps app; stale information; profile deletion. Preserve existing data and provide clear recovery messages.

## Acceptance criteria / MVP release gate
- No-login profile creation; multiple independent profiles.
- Conditions, allergies, medicines, treatment notes and history.
- Supported PDFs/images survive app restart and reopen.
- Contacts, doctors, hospitals visible offline.
- One-action Emergency Mode with defined hierarchy and unknown labels.
- Call handoff with visible phone number.
- Core app usable in airplane mode.
- No medical records/documents transmitted remotely.
- Agreed local encryption and device security.
- Encrypted backup and successful restore.
- Confirmed profile/all-data deletion.
- Clear local-storage/data-loss explanation.
- No clinical verification claims, diagnosis or treatment advice.

## Roadmap boundary
MVP: all features above. Phase 2: limited user-approved QR emergency card, printable/downloadable emergency PDF, Hindi/Gujarati, local medication/insurance expiry reminders, optional online nearby hospital discovery clearly distinguished from saved data, caregiver handover/controlled export, widgets/lock-screen shortcuts where allowed. Phase 3: on-device OCR with user review, categorisation, optional encrypted sync only if requested, consent-based provider integrations, advanced emergency workflows. Do not implement Phase 2/3 in MVP without approval.
