# LifeVault — AI Development Kit
**Application ID:** `com.samyukt.lifefvault`  
**Product:** Offline Medical Emergency Folder  
**Source of truth:** `PRD.md` (the supplied LifeVault PRD, Version 1.0, 19 December 2026)

## Purpose
This repository kit is the operating manual for building LifeVault with Antigravity (or another coding agent). It defines product boundaries, architecture, security constraints, execution workflow, verification, release and Git governance.

## Start here
1. Read `PRD.md` completely.
2. Read `AGENTS.md` (and the tool-specific `CODEX.md` / `CLAUDE.md`).
3. Read `CONSTRAINTS.md`, `ARCHITECTURE.md`, `SECURITY.md`, `DECISIONS.md` and `ROADMAP.md`.
4. Inspect the existing repository before changing anything. Record its actual state in `HANDOVER.md`.
5. Implement only one atomic task at a time from `ROADMAP.md`.
6. Run the checks in `CHECKLIST.md`; update `BUGS.md`, `DIFFS.md` and `HANDOVER.md`.
7. Commit only verified, meaningful changes. Never fabricate commits, test results or release status.

## Required stack
- Flutter / Dart, Android-first unless the product owner explicitly approves iOS scope.
- Fastlane for Android release automation and Play Store upload.
- Local-first architecture. No mandatory account, backend, cloud database or remote API in MVP.
- Encrypted local database and encrypted app-private document storage.
- Platform secure key storage (Android Keystore; iOS Keychain if iOS is enabled).
- The exact package versions and libraries must be checked against current Flutter/Dart compatibility before approval. `DEPENDENCIES.md` is the allowlist and approval process.

## Design system
- Light and dark themes.
- Five user-selectable accent colours, each with accessible light/dark variants.
- Consistent typography, spacing, component states and semantic colours.
- Emergency Mode prioritises legibility, contrast and speed over decoration.
- Never communicate meaning through colour alone; pair colour with labels/icons.

## Scope guard
MVP requirements are in `PRD.md`. Phase 2 and Phase 3 features must not silently enter MVP. Any change to scope, data handling, security, dependencies or architecture requires a documented decision.

## Naming
Use `LifeVault` in product-facing UI. Use Android application ID `com.samyukt.lifefvault` exactly unless the owner explicitly authorises a change. Do not silently “correct” the spelling.
