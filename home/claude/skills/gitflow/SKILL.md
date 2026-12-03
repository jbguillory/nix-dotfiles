---
name: gitflow
description: >
  Owns the full author-side Git and GitLab workflow: issue creation, MR-linked branches,
  committing, pushing, pre-merge checklist, responding to reviewer feedback, and post-merge
  cleanup. Invoke this skill proactively — do not commit, push, branch, create issues, open MRs,
  respond to reviewer feedback, or close issues without first consulting this skill. Trigger on any
  mention of: planning a change, implementing a feature, fixing a bug, creating a GitLab issue,
  branching, committing, squashing, rebasing, reviewer comments, closing an MR, or post-merge
  cleanup. When in doubt, trigger — it is better to load this skill unnecessarily than to miss it.
allowed-tools: Bash, Read, Write, Glob, Grep
---

Local conventions and active work (machine-local, kept out of this skill so it stays generic):

!`S="${XDG_STATE_HOME:-$HOME/.local/state}/gitflow"; cat "$S/conventions.md" 2>/dev/null || echo "No conventions file at $S/conventions.md: no team label, no custom commit scopes."; echo; cat "$S/projects/$(basename "$(git rev-parse --show-toplevel 2>/dev/null)").md" 2>/dev/null || echo "No active work tracked."`

## Phase Detection — REQUIRED FIRST STEP

Detect the phase, then read the reference file using the Read tool before doing anything else.

| Signal | Phase | Output | Reference |
|---|---|---|---|
| "figure out", "thinking about", "plan", "design", "I want to", "we need to", problem statement | Design | GitLab issue | `references/design-workflow.md` |
| "let's start", "implement", "I wrote", "I fixed", "I changed", work already done or ready to commit | Coding | Commits + pushed branch | `references/coding-workflow.md` |
| "ready for review", "pre-merge", "squash", "rebase" | Pre-merge | Clean history, reviewer assigned | `references/pre-merge.md` |
| "addressing comments", "reviewer feedback", "responding to review" | Review | Fixup commits + thread replies | `references/review-workflow.md` |
| "merged", "closing", "won't fix", "duplicate", "blocked" | Post-merge | Closed issue, clean worktree | `references/post-merge.md` |

Do not rely on memory or prior sessions — always read the reference file fresh. If an issue already exists from a prior design session, skip issue creation.

See [references/work-tracking.md](references/work-tracking.md) for state file format and update rules.

## Core Guardrails

- **Issue first**: never create a branch or commit without a GitLab issue.
- **MR before local branch**: never run `git checkout -b`, `git branch`, or `git worktree add` before the MR exists on GitLab. Branch creation happens via `--create-source-branch` on `glab mr create`. The local worktree tracks the remote branch after the MR is created.
- **Always link issue to MR**: `glab mr create` must always include `--related-issue <issue-number>` and `--copy-issue-labels`. These are not optional — omitting them breaks the issue-MR relationship and label sync in GitLab.
- **Sign every commit**: always `-S -s`. Never omit either flag.
- **Push immediately after every commit**.
- **One issue per logical change**: flag bundled unrelated changes.
- **Confirm at phase transitions**: design → coding → pre-merge.
- **Always close the loop**: every terminal state must set final issue status.
- **Run `glab` from inside the repo** so it infers the project; pass `-R <group/project>` only when acting on a different project. Use `--output json` with `jq` whenever you parse output.
- **Local conventions win**: the conventions file shown above (team label, commit scopes) overrides the generic defaults in the reference files.
