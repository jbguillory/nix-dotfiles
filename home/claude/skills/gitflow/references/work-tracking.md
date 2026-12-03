# Work Tracking

Maintain a state file at `${XDG_STATE_HOME:-$HOME/.local/state}/gitflow/projects/<repo-name>.md` (create the directory if missing).

This lives outside the skill directory on purpose: the skill may be a read-only symlink (managed by Nix), and the state contains work-specific issue titles that must not be committed to a dotfiles repo.

## Format

```markdown
# <repo-name>

hub: ~/Projects/<repo-name>
worktree_root: ~/worktrees/<repo-name>

| Issue | Title | MR | Branch | Worktree | Phase | Reviewer |
|---|---|---|---|---|---|---|
| #42 | Add retry to webhook client | !37 | 42-add-retry-to-webhook-client | ~/worktrees/<repo-name>/42-add-retry-to-webhook-client | coding | @user |
```

`hub` is the path to the repo used as the git hub (bare or non-bare).
`worktree_root` is the directory where per-feature worktrees are created.

## Rules

- **Create a row** when an issue is opened (Phase: `design`)
- **Fill in MR, Branch, and Worktree** when the coding phase begins (Phase: `coding`)
- **Leave Worktree blank** for in-flight items that predate the worktree model
- **Fill in Reviewer** when assigned (Phase: `pre-merge/review`)
- **Update Phase** as work progresses: `design` → `coding` → `pre-merge` → `review`
- **Remove the row** when the MR is merged or the issue is closed

Use this table to orient at the start of each session without a GitLab lookup.
