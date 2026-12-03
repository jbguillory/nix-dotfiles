# Pre-merge Checklist

## Step 1 — Rebase and Autosquash

```sh
# Non-interactive: autosquash still needs -i, but `:` as the sequence editor
# accepts the generated todo list as-is (no editor is available to the agent).
GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash origin/main
```

Resolve any conflicts. Verify the commit log is clean after rebase.

## Step 2 — Commit Audit

For each commit verify:

- Format: `<type>(<scope>): <subject>`
- `Changelog:` trailer present where appropriate
- GPG signing: `git log --show-signature`
- No WIP, temp, or unclear messages

## Step 3 — Branch Hygiene

- No uncommitted changes
- Rebased on latest `origin/main`
- Force push: `git push --force-with-lease`

## Step 4 — Assign Reviewer + Mark Ready

Ask the user who should review, then assign and mark ready in one step:

```sh
glab mr update <mr-id> --reviewer <gitlab-username> --ready
```

Never assign a reviewer and leave the MR in Draft.

Set linked issue status → `Under review`.

## Step 5 — MR Readiness Confirmation

- MR title follows conventional commit format
- MR squash option is **off**
- MR has appropriate labels
- MR is visible as ready for review
