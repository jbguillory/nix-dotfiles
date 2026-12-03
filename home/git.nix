# Git extras on both machines (from fzakaria/nix-home's git.nix).
#
# The shared ~/.gitconfig (home/git/.gitconfig) still holds identity, signing
# and aliases; home-manager writes these to ~/.config/git/config, which git
# reads first, so the two layer.
{ pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings.merge.conflictStyle = "zdiff3"; # show the common ancestor in conflicts
    # Don't pin gpg.program to Nix's gnupg: git uses whichever `gpg` is on
    # PATH (Homebrew's on the Mac, the system one on NixOS), matching the
    # agent that holds the signing key.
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

  # `git absorb` turns staged fixes into fixup! commits aimed at the right
  # earlier commits, so `git rebase -i --autosquash` folds them in. Pairs with
  # the gitflow skill's fixup workflow. `git absorb --and-rebase` does both.
  home.packages = [ pkgs.git-absorb ];
}
