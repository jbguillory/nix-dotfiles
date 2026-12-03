# Conventional Commits — Project-Specific Rules

Standard CC format applies (`<type>[(<scope>)][!]: <description>`). This file covers only project-specific conventions.

## Scope

Use the scope rule from the conventions file if it defines one. Otherwise use the name of the component, module or package being changed; omit for broad or cross-cutting changes.

## Footers

- `Changelog: <value>` — values: `breaking-change` | `feature` | `fix` | `performance` | `refactor` | `docs` | `chore` | `deprecated` | `security`
- Include `Changelog:` on every commit that belongs in release notes. Omit for fixups, typos, and CI-only changes.
- `refs: #<n>` — reference an issue without closing it
- `fixes: #<n>` — close an issue on merge

## Breaking Changes

Use both mechanisms together:
1. `!` suffix: `feat(auth)!: remove legacy login`
2. `BREAKING CHANGE: <description>` footer

Set `Changelog: breaking-change` when breaking.

## Committing

Run `git diff --staged` before writing the message.

Multi-line:
```bash
git commit -S -s -m "$(cat <<'EOF'
<subject line>

<body>

<footer(s)>
EOF
)"
```

Subject-only: `git commit -S -s -m "<subject line>"`

Do not stage or unstage anything. Commit exactly what is staged.
