# Claude Code on the Framework (NixOS), managed by home-manager. Pattern
# borrowed from fzakaria/nix-home. Imported from home/linux only; the Mac's
# Claude Code setup is left alone.
#
# - Claude Code from numtide/llm-agents.nix, telemetry off
# - the generic gitflow skill from ./claude/skills
# - LSP servers, and a global CLAUDE.md explaining how NixOS differs, plus
#   fzakaria's code/writing style rules (./claude/style.md)
# - a status line with session cost and plan usage (ccusage)
# - hooks that check Claude's own edits to this repo (./claude/hooks.nix), and
#   a permission rule that asks before anything activates a new system
#
# Work-specific gitflow data (team label, commit scopes, tracked issues) is
# NOT in this repo; it lives in ~/.local/state/gitflow/. Copy it over from
# the Mac when setting up (see hosts/framework/INSTALL.md).
{
  config,
  pkgs,
  inputs,
  ...
}:
let
  dotfiles = "${config.home.homeDirectory}/personal/nix-dotfiles";
  hooks = import ./claude/hooks.nix {
    inherit pkgs;
    repo = dotfiles;
    host = "framework";
  };

  # From numtide/llm-agents.nix: current within a day (update with
  # `nix flake update llm-agents`). Its wrapper disables the self-updater and
  # puts bubblewrap + socat on PATH for Claude Code's Linux sandbox.
  # disableTelemetry also sets CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC, which
  # breaks `claude remote-control`; flip it to false if you want that.
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  claudeCode = llmAgents.claude-code.override { disableTelemetry = true; };

  # Status line: ccusage's line (model, session/day cost, burn rate) plus the
  # subscription usage Claude Code passes on stdin (rate_limits.five_hour /
  # seven_day, Pro/Max only, filled after the first reply). ccusage runs
  # --offline (its default) with bundled pricing, so nothing is fetched.
  statusLine = pkgs.writeShellScript "claude-statusline" ''
    input=$(cat)
    line=$(printf '%s' "$input" | ${llmAgents.ccusage}/bin/ccusage statusline --offline)
    plan=$(printf '%s' "$input" | ${pkgs.jq}/bin/jq -r '
      [ (.rate_limits.five_hour.used_percentage | select(. != null) | "5h \(. | floor)%"),
        (.rate_limits.seven_day.used_percentage | select(. != null) | "7d \(. | floor)%") ]
      | join(" ")' 2>/dev/null)
    if [ -n "$plan" ]; then
      printf '%s | plan %s\n' "$line" "$plan"
    else
      printf '%s\n' "$line"
    fi
  '';

  # Settings owned by Nix are passed with --settings rather than written to
  # ~/.claude/settings.json: Claude Code saves /model and /config changes to
  # that file, which a read-only store symlink would break. The --settings
  # layer wins over the user file. (Same approach as fzakaria/nix-home.)
  nixSettings = (pkgs.formats.json { }).generate "claude-code-nix-settings.json" {
    statusLine = {
      type = "command";
      command = "${statusLine}";
    };

    hooks = {
      # Parse (and in this repo, nixfmt-check) every .nix file Claude edits.
      PostToolUse = [
        {
          matcher = "Edit|MultiEdit|Write";
          hooks = [
            {
              type = "command";
              command = "${hooks.checkEdit}/bin/claude-nix-check-edit";
              timeout = 30;
            }
          ];
        }
      ];
      # Before Claude finishes, evaluate the system if this repo changed.
      Stop = [
        {
          hooks = [
            {
              type = "command";
              command = "${hooks.checkStop}/bin/claude-nix-check-stop";
              timeout = 300;
            }
          ];
        }
      ];
    };

    # Anything that activates a new system (switch, boot, test) needs my
    # approval, even in auto-accept mode. Validating stays free: `nix build`
    # and `nix eval` don't match these. All of nixos-rebuild and `nh os` are
    # covered, so flags placed before the verb can't slip past.
    permissions.ask = [
      "Bash(nixos-rebuild:*)"
      "Bash(sudo nixos-rebuild:*)"
      "Bash(nh os:*)"
      "Bash(sudo nh os:*)"
    ];
  };

  # Wrap claude so every launch adds --settings. `claude remote-control` (rc)
  # rejects global flags before its verb, so it is passed through untouched.
  claudeWrapped = pkgs.symlinkJoin {
    name = "claude-code-${claudeCode.version}";
    inherit (claudeCode) version;
    paths = [ claudeCode ];
    postBuild = ''
      rm $out/bin/claude
      cat > $out/bin/claude <<EOF
      #! ${pkgs.bash}/bin/bash -e
      case "\''${1:-}" in
        rc | remote-control) exec -a "\$0" ${claudeCode}/bin/claude "\$@" ;;
      esac
      exec -a "\$0" ${claudeCode}/bin/claude --settings ${nixSettings} "\$@"
      EOF
      chmod +x $out/bin/claude
    '';
    inherit (claudeCode) meta;
  };
in
{
  programs.claude-code = {
    enable = true;
    package = claudeWrapped;

    skills.gitflow = ./claude/skills/gitflow;

    # Leave `settings` unset so ~/.claude/settings.json stays writable:
    # Claude Code saves /model and /config changes there.

    context = ''
      # Host: framework (NixOS)

      This machine runs NixOS with a flake-based config at
      `~/personal/nix-dotfiles` (host `framework`). It is not an FHS Linux box.

      - Do not install tools imperatively (`pip install`, `npm -g`,
        `go install` into a global path, `cargo install`, `curl | sh`).
        For one-off use prefer comma: `, <cmd> <args>` runs any nixpkgs
        command without installing it (it finds the package itself). If the
        package name matters, use `nix shell nixpkgs#<pkg> -c <cmd>` or
        `nix run nixpkgs#<pkg> -- <args>`. For something permanent, tell me to
        add it to `home/cli-packages.nix` instead of installing it.
      - Unfree tools (terraform, vault, ...) are not in comma's index and are
        blocked by plain `nix shell`. Use `unfree <pkg> [args]` (a zsh function:
        `NIXPKGS_ALLOW_UNFREE=1 nix shell --impure nixpkgs#<pkg>`); the first run
        compiles from source, so mention that before starting it.
      - In a project repo, prefer its `flake.nix` dev shell (`nix develop`, or
        direnv if there is an `.envrc`) over global tools.
      - Downloaded prebuilt binaries often fail (no `/lib/ld-linux*`).
        nix-ld is enabled so some work; prefer a nixpkgs build, or
        `nix run nixpkgs#steam-run -- ./binary` as a last resort.
      - Docker runs natively (no Docker Desktop); my user is in the docker group.
      - Validate config changes without switching:
        `nix build ~/personal/nix-dotfiles#nixosConfigurations.framework.config.system.build.toplevel`.
        Apply with `nh os switch` (or `sudo nixos-rebuild switch --flake
        ~/personal/nix-dotfiles#framework`), but ask me before switching (a
        permission rule enforces this).
      - Hooks check your work on `~/personal/nix-dotfiles`: every `.nix` edit is
        parsed and nixfmt-checked, and before you finish, the whole system is
        evaluated. When one reports an error, fix it; don't work around it.
        Flakes only see files git tracks, so `git add` new `.nix` files.

    ''
    + builtins.readFile ./claude/style.md;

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
