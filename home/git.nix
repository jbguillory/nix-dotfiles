# Git extras (from fzakaria/nix-home's git.nix).
#
# The shared ~/.gitconfig (home/git/.gitconfig) still holds identity, signing
# and aliases; home-manager writes these to ~/.config/git/config, which git
# reads first, so the two layer.
{ pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings.merge.conflictStyle = "zdiff3"; # show the common ancestor in conflicts
    # Don't pin gpg.program to a separate Nix gnupg: git uses the system `gpg`
    # (programs.gnupg.agent in hosts/framework), matching the running agent.
    signing.format = null;
  };

  # Syntax-highlighted diffs as git's pager (diff, log, show, blame).
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      line-numbers = true;
      navigate = true; # n / N jumps between files
    };
  };

  # GitHub CLI. gitCredentialHelper (on by default) makes git use `gh auth
  # git-credential` for https://github.com, so pushes reuse gh's login. The
  # token itself is not managed here: run `gh auth login` once per machine
  # (it lands in ~/.config/gh/hosts.yml; see the README checklist).
  programs.gh = {
    enable = true;
    settings.git_protocol = "https";
  };

  # `git absorb` turns staged fixes into fixup! commits aimed at the right
  # earlier commits, so `git rebase -i --autosquash` folds them in. Pairs with
  # the gitflow skill's fixup workflow. `git absorb --and-rebase` does both.
  home.packages = [ pkgs.git-absorb ];
}
