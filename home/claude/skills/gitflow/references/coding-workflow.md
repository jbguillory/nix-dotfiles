# Coding Workflow

**Order is mandatory**: create the MR first (which creates the branch on GitLab), then create the local worktree from that remote branch, then commit. Never create a local branch before the MR exists.

## Step 1 — Create MR + Branch

```sh
glab mr create --related-issue <issue-number> --copy-issue-labels --create-source-branch --remove-source-branch --draft --description <description>
```

- `--related-issue <issue-number>` and `--copy-issue-labels` are REQUIRED on every MR create. Never omit them.
- Do NOT pass `--title` on `glab mr create`. Omitting `--title` causes `glab` to derive the branch name from the issue as `<issue-number>-<slug>`. Passing `--title` overrides this and produces a title-only slug with no issue number. Set the MR title afterward: `glab mr update <id> --title "<title>"`.
- Do NOT pass `--source-branch`. Let `--create-source-branch` + `--related-issue` derive it automatically.
- Do NOT enable squash on the MR — squashing happens locally via autosquash rebase.
- Omit `--remove-source-branch` for long-lived or protected branches (`main`, `release/*`).
- A 409 ("another open MR already exists") is expected if the MR was pre-created; the branch is still created.

**If the issue was skipped**: create the issue first, then link it: `glab mr update <id> --description "$(glab mr view <id> --output json | jq -r '.description')\n\nCloses #<issue-number>"`.

**MR description must conform to local project standards and cover:**

- Approach chosen and why
- What is actually changing in behavior, architecture, or system state
- Non-obvious decisions, tradeoffs, or constraints
- Reviewer checklist: what to validate, how to test locally, deployment ordering

Create a worktree and set issue status → `In progress`:

```sh
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/gitflow/projects/$(basename $(git rev-parse --show-toplevel)).md"
HUB=$(grep '^hub:' "$STATE_FILE" 2>/dev/null | awk '{print $2}' | sed "s|^~|$HOME|")
WORKTREE_ROOT=$(grep '^worktree_root:' "$STATE_FILE" 2>/dev/null | awk '{print $2}' | sed "s|^~|$HOME|")
HUB="${HUB:-$(git rev-parse --show-toplevel)}"
WORKTREE_ROOT="${WORKTREE_ROOT:-$HOME/worktrees/$(basename $(git rev-parse --show-toplevel))}"
BRANCH=$(glab mr view <id> --output json | jq -r '.source_branch')
WORKTREE_PATH="${WORKTREE_ROOT}/${BRANCH}"

git -C "$HUB" config worktree.useRelativePaths true
git -C "$HUB" fetch origin
mkdir -p "$WORKTREE_ROOT"
if [ -d "$WORKTREE_PATH" ]; then
  echo "Worktree already exists at $WORKTREE_PATH — reusing."
else
  git -C "$HUB" worktree add "$WORKTREE_PATH" "origin/${BRANCH}" --track
fi
```

Record `$WORKTREE_PATH` in the `Worktree` column of the state table.

## Step 2 — Commit

Stage thoughtfully: group related changes, split unrelated ones.

- **New logical change**: read `references/conventional-commits.md`, generate the message, and commit. For each new commit type, sync labels:

  ```sh
  glab issue update <iid> --add-label "kind/<type>"
  glab mr update <id> --add-label "kind/<type>"
  ```

- **Iterating on an existing commit**: `git commit --fixup=<hash>`. Fixups are squashed during pre-merge rebase.

## Step 3 — Push

Push after every commit: `git push`.

## Transition

When the feature is complete, load `references/pre-merge.md`.
