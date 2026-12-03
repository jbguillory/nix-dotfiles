# Design Workflow

Output: a GitLab issue. No branch or MR yet.

## Steps

1. **Confirm scope** with the user before creating the issue.
2. **Find the epic** (only if the conventions file defines a team label; otherwise skip this step): query open epics carrying that label from the current project's group and its parent groups, then match against the issue:
   - Match: announce — "Selecting &\<id\> \<epic-title\>"
   - Ambiguous (2+ equally relevant): present candidates, ask to pick or skip
   - No match: skip — "No matching epic found; assign manually if needed"
3. **Create the issue**: title describes the change or problem, labels `<team label from the conventions file, if any>,kind/<type>`. Include `--epic <id>` if one was selected.
4. **Write the description**: state the problem (not the solution), list constraints and non-goals, include relevant links and prior art. Do NOT include implementation steps.
5. **Set status → Backlog**.
6. **Confirm the issue number** with the user.

## Transition

When the user is ready to implement, load `references/coding-workflow.md`.
