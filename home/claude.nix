# Claude Code on the Framework (NixOS), managed by home-manager. Pattern
# borrowed from fzakaria/nix-home. Imported from home/linux only; the Mac's
# Claude Code setup is left alone.
#
# - Claude Code from numtide/llm-agents.nix, telemetry off
# - the generic gitflow skill from ./claude/skills
# - LSP servers, and a global CLAUDE.md explaining how NixOS differs
#
# Work-specific gitflow data (team label, commit scopes, tracked issues) is
# NOT in this repo; it lives in ~/.local/state/gitflow/. Copy it over from
# the Mac when setting up (see hosts/framework/INSTALL.md).
{ pkgs, inputs, ... }:
let
  # From numtide/llm-agents.nix: current within a day (update with
  # `nix flake update llm-agents`). Its wrapper disables the self-updater and
  # puts bubblewrap + socat on PATH for Claude Code's Linux sandbox.
  # disableTelemetry also sets CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC, which
  # breaks `claude remote-control`; flip it to false if you want that.
  claudeCode =
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code.override {
      disableTelemetry = true;
    };
in
{
  programs.claude-code = {
    enable = true;
    package = claudeCode;

    skills.gitflow = ./claude/skills/gitflow;

    # Leave `settings` unset so ~/.claude/settings.json stays writable:
    # Claude Code saves /model and /config changes there.

    context = ''
      # Host: framework (NixOS)

      This machine runs NixOS with a flake-based config at
      `~/personal/nix-dotfiles` (host `framework`). It is not an FHS Linux box.

      - Do not install tools imperatively (`pip install`, `npm -g`,
        `go install` into a global path, `cargo install`, `curl | sh`).
        For one-off use: `nix shell nixpkgs#<pkg> -c <cmd>` or
        `nix run nixpkgs#<pkg> -- <args>`. For something permanent, tell me to
        add it to `home/cli-packages.nix` instead of installing it.
      - In a project repo, prefer its `flake.nix` dev shell (`nix develop`, or
        direnv if there is an `.envrc`) over global tools.
      - Downloaded prebuilt binaries often fail (no `/lib/ld-linux*`).
        nix-ld is enabled so some work; prefer a nixpkgs build, or
        `nix run nixpkgs#steam-run -- ./binary` as a last resort.
      - Docker runs natively (no Docker Desktop); my user is in the docker group.
      - Validate config changes without switching:
        `nix build ~/personal/nix-dotfiles#nixosConfigurations.framework.config.system.build.toplevel`.
        Apply with `sudo nixos-rebuild switch --flake ~/personal/nix-dotfiles#framework`,
        but ask me before switching.
    '';

    # Language servers Claude can use for go-to-definition, references and
    # diagnostics. Referenced by store path so they work regardless of PATH.
    lspServers = {
      gopls = {
        command = "${pkgs.gopls}/bin/gopls";
        args = [ "serve" ];
        extensionToLanguage.".go" = "go";
      };
      nixd = {
        command = "${pkgs.nixd}/bin/nixd";
        extensionToLanguage.".nix" = "nix";
      };
      pyright = {
        command = "${pkgs.pyright}/bin/pyright-langserver";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".py" = "python";
          ".pyi" = "python";
        };
      };
      yaml = {
        command = "${pkgs.yaml-language-server}/bin/yaml-language-server";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".yaml" = "yaml";
          ".yml" = "yaml";
        };
      };
      rust-analyzer = {
        command = "${pkgs.rust-analyzer}/bin/rust-analyzer";
        extensionToLanguage.".rs" = "rust";
      };
    };
  };
}
