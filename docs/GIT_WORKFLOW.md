# GIT WORKFLOW — Real commits and GitHub pushes
## Branching
- Keep the owner-approved default branch protected.
- Use `feat/<roadmap-id>-short-name`, `fix/...`, `docs/...`, `test/...`, `release/...`.
- Do not work directly on protected release branches unless repository policy says so.

## Commit format
`type(scope): concise imperative summary`
Examples:
- `docs(architecture): define local storage boundaries`
- `feat(profiles): add profile creation flow`
- `test(backup): cover corrupt archive rejection`
- `fix(emergency): preserve unknown allergy state`

## Commit requirements
- Each commit is coherent, meaningful and buildable where practical.
- Tests accompany behaviour changes.
- No secrets, generated junk, unrelated formatting or unfinished placeholders.
- Review `git diff --check`, full diff and staged file list.
- Record actual hash in `DIFFS.md`.

## Push
Before push: confirm remote, branch, upstream, clean state and no secret files. Push normally; no force push. If remote is not configured or permission fails, report that honestly and leave a local commit.

## 180-task target
`ROADMAP.md` defines 180 atomic work items. This is a planning structure, not a demand for exactly one commit per item. A real implementation may produce more or fewer than 180 commits. Never create no-op commits, split one change artificially, or invent hashes to meet a quota.
