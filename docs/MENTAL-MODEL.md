# MENTAL MODEL — LifeVault in plain English
LifeVault is a secure folder on one phone. It is not a medical brain, hospital network or cloud account.

A person profile is the container for one person's medical facts and linked information. The user types or imports the facts; LifeVault stores and organises them but does not decide whether they are medically true.

The database stores structured facts and document metadata. Actual document bytes live in a private encrypted file vault. A secure key held through the operating system protects the database/files. The app lock controls access to the local app; it is not an online account.

Emergency Mode is a read-optimised view of one selected profile. It puts the most urgent information first, shows what is unknown, makes freshness visible and gives deliberate call/document/map handoffs. It never diagnoses or claims a phone call worked.

Contacts and doctors can be linked to more than one profile. Hospitals are saved records, not a live directory. Insurance records describe what the user entered; they do not guarantee coverage.

Backup is the user's portable encrypted copy of the database and documents. Restore first validates the entire backup in isolation, then asks before replacing or merging. Losing both device and backup/passphrase can mean permanent loss.

Everything essential works offline. The app does not upload medical data in MVP. A map, call or SMS handoff may depend on another app or network, so LifeVault shows the saved details as fallback.

The theme system is separate from medical meaning: light/dark controls brightness; one of five accents controls brand emphasis. Never use accent colour alone to communicate allergy severity or clinical urgency.
