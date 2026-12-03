# Review Workflow

## Step 1 — Read All Threads

Read every open discussion thread before doing anything else.

## Step 2 — Propose Resolutions

For each thread, present:
- The reviewer's feedback (quoted briefly)
- Your proposed response: agree (with the specific change you'd make), disagree (with reasoning), or needs clarification

Wait for the user to approve, modify, or reject each proposal before making any changes.

## Step 3 — Implement Approved Changes

For each approved fix, stage and commit as a fixup:

```sh
git commit --fixup=<hash>
```

Then reply on the thread describing what was done. Never open a new top-level note.

## Step 4 — Push

```sh
git push
```

## Step 5 — Clean Up

Re-run the pre-merge workflow.
