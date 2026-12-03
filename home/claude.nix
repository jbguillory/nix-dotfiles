# Claude Code, managed by home-manager (pattern borrowed from fzakaria/nix-home).
#
# Both machines: the generic gitflow skill from ./claude/skills.
# Work-specific gitflow data (team label, commit scopes, team members, tracked
# issues) is NOT in this repo; it lives in ~/.local/state/gitflow/ on work
# machines. Copy that directory over when setting up a new work machine.
#
# Linux only: Claude Code itself from nixpkgs (no Homebrew cask there), LSP
# servers, and a global CLAUDE.md that teaches Claude how NixOS differs.
# On macOS the binary stays the Homebrew cask, and home-manager's LSP support
# needs a Nix-installed binary, so those parts are off there.
{ lib, pkgs, inputs, ... }:
let
  isLinux = pkgs.stdenv.isLinux;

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
    package = if isLinux then claudeCode else null;

    skills.gitflow = ./claude/skills/gitflow;

    # Leave `settings` unset so ~/.claude/settings.json stays writable:
    # Claude Code saves /model and /config changes there.

    context = lib.mkIf isLinux ''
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
    lspServers = lib.mkIf isLinux {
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
