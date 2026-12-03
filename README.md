# nix-dotfiles

One flake for my machines: nix-darwin + home-manager on the MacBook, and
NixOS + home-manager on the Framework laptop (branch `framework-nixos` until
it is merged).

| Path | What |
|---|---|
| `flake.nix` | inputs, and the `MacBook-Pro` / `framework` configurations |
| `hosts/macbook/` | nix-darwin system config, Homebrew |
| `hosts/framework/` | NixOS system config, disk layout, install runbook (`INSTALL.md`) |
| `modules/nixos/` | NixOS modules (Hyprland desktop, fingerprint lid fix) |
| `home/` | home-manager: `home.nix` shared, `darwin.nix` Mac, `linux/` Framework |
| `home/claude*` | Claude Code config and skills (Framework) |
| `.githooks/`, `scripts/leak-check` | pre-push guard against publishing sensitive lines |

Apply changes:

```sh
sudo darwin-rebuild switch --flake ~/personal/nix-dotfiles#MacBook-Pro   # Mac
nh os switch                                                             # Framework
```

## Local, untracked files (TODO on every new machine)

This repo is public, so anything work-specific or personal lives in local
files that the config reads if they exist. None of them are committed. On a
new machine, work through this list:

- [ ] **Enable the pre-push guard** in this clone:
      `git config core.hooksPath .githooks`
- [ ] **Leak patterns** for the guard: copy
      `.githooks/leak-patterns.example` to `~/.config/git/leak-patterns` and
      fill in the placeholders (company email domain, internal hostnames,
      cloud account naming). Exceptions: `.githooks/leak-allow.example` to
      `~/.config/git/leak-allow`.
- [ ] **Work shell aliases** (account logins etc.):
      `~/.zsh_custom_aliases/*.zsh`, sourced by `home/zsh/aliases`. Copy from
      the old machine if needed.
- [ ] **Shell environment** (work Go module settings etc.): any
      `~/.zshenv.d/*.zsh`, sourced by `home/zsh/.zshenv`. Copy from the old
      machine.
- [ ] **Work git identity and signing**: `~/workspace/.gitconfig-work`,
      included for repos under `~/workspace/`. Copy from the old machine.
- [ ] **Git overrides**: `~/.gitconfig.local` (included by `home/git/.gitconfig`).
- [ ] **GPG signing key** (work repos sign every commit): export on the old
      machine, import and trust on the new one. Steps in
      `hosts/framework/INSTALL.md`.
- [ ] **gitflow skill state** (team label, commit scopes, tracked issues):
      copy `~/.local/state/gitflow/` from the old machine.
- [ ] **Nix netrc** for private flake inputs: `~/.netrc` (its path is added to
      `~/.config/nix/nix.conf` on activation).
- [ ] Optional: **shell history**, `~/.local/share/atuin/history.db`.

## Leak guard

`.githooks/pre-push` runs `scripts/leak-check` on every commit about to be
pushed and blocks the push if an added line matches a sensitive pattern.
Built-in patterns cover generic credentials only (private keys, AWS, GitHub,
GitLab and Slack tokens); organisation-specific patterns come from the local
`~/.config/git/leak-patterns`, so the public repo never lists them. CI
(`.github/workflows/leak-check.yml`) runs the same script with the built-in
patterns as a backstop.

Allow a line on purpose with a regex in `~/.config/git/leak-allow` or the
marker `leak-check: allow` on the line; skip once with `git push --no-verify`.
