# Post-merge and Closure

## After Merge

Set issue status → `Done`.

## Won't Implement

```sh
glab issue close <iid>
```

Set status → `Won't do`.

## Duplicate

```sh
glab issue close <iid>
```

Set status → `Duplicate`.

## Blocked

```sh
glab issue note <iid> -m "Blocked: <reason>"
```

Set status → `Blocked`. When the blocker resolves, transition back to `In progress`.

## Local Cleanup

```sh
rm -f /tmp/*<issue-number>* /tmp/*<branch-name>*

STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/gitflow/projects/$(basename $(git rev-parse --show-toplevel)).md"
HUB=$(grep '^hub:' "$STATE_FILE" 2>/dev/null | awk '{print $2}' | sed "s|^~|$HOME|")
HUB="${HUB:-$(git rev-parse --show-toplevel)}"
WORKTREE_PATH=<worktree path from state table row>

if [ -n "$WORKTREE_PATH" ] && [ -d "$WORKTREE_PATH" ]; then  # skip if Worktree cell is blank
  git -C "$HUB" worktree remove "$WORKTREE_PATH" --force
  git -C "$HUB" worktree prune
fi

git -C "$HUB" fetch --prune
git -C "$HUB" branch -d <branch-name>
```

## Rules

- Never leave a closed issue in `Under review` or `In progress`.
- Every terminal state must have a final status set before moving on.
- Always run local cleanup before considering the issue done.
