# ROLLBACK — Safe recovery recipes
## Before every task
- Confirm clean working tree or explicitly preserve existing user changes.
- Record `git status --short`, current branch and `git rev-parse HEAD`.
- Never overwrite uncommitted user work.

## Undo an uncommitted file change
Review first:
```bash
git diff -- path/to/file
git diff --cached -- path/to/file
```
If and only if the change is agent-created and owner-approved to discard:
```bash
git restore --worktree -- path/to/file
git restore --staged -- path/to/file
```

## Revert a committed change safely
```bash
git log --oneline -10
git show --stat <commit>
git revert <commit>
```
For a range, inspect every commit and use `git revert <oldest>^..<newest>` only after review. Resolve conflicts carefully and run all checks. Do not use reset to erase shared history.

## Roll back a release
- Stop promotion/upload.
- Identify exact version/build and release track.
- Follow Play Console staged rollout halt/deactivate procedures available to the release owner.
- Do not overwrite signing credentials or publish an older build with reused version code.
- Record incident, affected users, data/migration compatibility and remediation.
- Database schema migrations must be forward-compatible or have a tested recovery path; mobile local data cannot be remotely rolled back.

## Never
- `git push --force` on shared branches.
- Delete remote tags or rewrite published history without explicit owner approval.
- Restore old database files over user data without validated backup and confirmation.
- Claim rollback succeeded before checking working tree/build/install behaviour.
