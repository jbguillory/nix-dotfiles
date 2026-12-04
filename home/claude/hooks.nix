# Claude Code hooks that check Claude's own work on this repo. Wired into
# Claude Code's settings by ../claude.nix.
#
# - checkEdit (PostToolUse): after Claude edits a .nix file, parse it, and in
#   this repo also check nixfmt formatting. Fast (well under a second).
# - checkStop (Stop): before Claude ends its turn, if this repo's .nix files
#   differ from upstream, evaluate the whole NixOS system. If it no longer
#   evaluates, Claude is sent back to fix it.
#
# A hook that exits 2 blocks, and Claude Code hands its stderr to Claude.
{
  pkgs,
  repo, # absolute path of this repo on the machine
  host, # nixosConfigurations.<host> to evaluate
}:
{
  checkEdit = pkgs.writeShellApplication {
    name = "claude-nix-check-edit";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.nixfmt
    ];
    # nix-instantiate comes from the system PATH.
    text = ''
      input=$(cat)
      file=$(jq -r '.tool_input.file_path // empty' <<<"$input")
      [[ "$file" == *.nix && -f "$file" ]] || exit 0

      if ! out=$(nix-instantiate --parse "$file" 2>&1 >/dev/null); then
        printf 'Nix syntax error in %s:\n%s\n' "$file" "$out" >&2
        exit 2
      fi

      # Formatting is only enforced here: other repos may use another formatter.
      case "$(realpath "$file")" in
        ${repo}/*)
          if ! nixfmt --check "$file" >/dev/null 2>&1; then
            printf '%s is not nixfmt-formatted. Run: nixfmt %s\n' "$file" "$file" >&2
            exit 2
          fi
          ;;
      esac
    '';
  };

  checkStop = pkgs.writeShellApplication {
    name = "claude-nix-check-stop";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.git
      pkgs.jq
    ];
    # nix comes from the system PATH.
    text = ''
      input=$(cat)
      session=$(jq -r '.session_id // "unknown"' <<<"$input")
      # true when Claude is already continuing because a Stop hook blocked it.
      continuing=$(jq -r '.stop_hook_active // false' <<<"$input")

      [[ -d ${repo}/.git ]] || exit 0
      cd ${repo}

      # Compare against upstream, so commits Claude made but hasn't pushed count.
      base=$(git rev-parse -q --verify '@{upstream}' || git rev-parse HEAD)
      untracked=$(git ls-files --others --exclude-standard -- '*.nix')
      if [[ -z "$(git diff --name-only "$base" -- '*.nix' flake.lock)" && -z "$untracked" ]]; then
        exit 0
      fi

      state="''${XDG_STATE_HOME:-$HOME/.local/state}/claude-nix-check"
      mkdir -p "$state"

      # Skip the evaluation if this exact tree already passed.
      key=$({
        git diff "$base" -- .
        git ls-files --others --exclude-standard -z -- '*.nix' | xargs -0r cat
      } | sha256sum | cut -d' ' -f1)
      [[ "$(cat "$state/last-ok" 2>/dev/null)" == "$key" ]] && exit 0

      attr="nixosConfigurations.${host}.config.system.build.toplevel.drvPath"
      if out=$(nix eval --raw "${repo}#$attr" 2>&1); then
        echo "$key" >"$state/last-ok"
        rm -f "$state/blocks-$session"
        exit 0
      fi

      # Count consecutive blocks; give up after 3 so Claude can't loop forever.
      [[ "$continuing" == true ]] || rm -f "$state/blocks-$session"
      n=$(($(cat "$state/blocks-$session" 2>/dev/null || echo 0) + 1))
      echo "$n" >"$state/blocks-$session"
      err=$(tail -n 25 <<<"$out")

      if ((n > 3)); then
        jq -n --arg m "nix-dotfiles still does not evaluate after 3 attempts. Last error:
      $err" '{systemMessage: $m}'
        exit 0
      fi

      {
        echo "The NixOS config in ${repo} no longer evaluates ($attr). Fix it before finishing:"
        echo "$err"
        if [[ -n "$untracked" ]]; then
          echo "Note: flakes only see files git tracks. Untracked .nix files (git add them if they are imported):"
          echo "$untracked"
        fi
      } >&2
      exit 2
    '';
  };
}
