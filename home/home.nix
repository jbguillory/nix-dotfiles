# home-manager config. Desktop (Hyprland) and Claude Code live in ./linux/.
{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
{
  imports = [
    ./vscode/vscode.nix
    ./zsh/zsh.nix
    ./firefox/firefox.nix
    ./git.nix
  ];

  # Install man pages for everything in home.packages (fzakaria/nix-home).
  home.extraOutputsToInstall = [ "man" ];

  # nh: `nh os switch` shows a package diff before switching. NH_FLAKE points at this repo, so no arguments needed.
  programs.nh = {
    enable = true;
    flake = "${config.home.homeDirectory}/personal/nix-dotfiles";
  };

  # Lets the legacy `nix-shell -p <unfree pkg>` work. Flake commands ignore
  # this file; for those use the `unfree` zsh function (home/zsh/functions).
  xdg.configFile."nixpkgs/config.nix".text = "{ allowUnfree = true; }\n";

  home.username = "john.guillory";
  home.homeDirectory = "/home/${config.home.username}";
  # Matches system.stateVersion: the Framework is a fresh install, so it
  # starts on current home-manager defaults. Never change it after install.
  home.stateVersion = "26.11";
  home.packages = [ ];

  home.file = {
    ".config/zsh".source = ./zsh;
    ".config/atuin".source = ./atuin;
    ".config/kitty".source = ./kitty;
    ".zshenv".source = ./zsh/.zshenv;
    ".config/nix".source = ./nix;
    ".config/k9s".source = ./k9s;
    ".gitconfig".source = ./git/.gitconfig;
    ".gitignore".source = ./git/.gitignore;
  };

  programs.lazyvim = {
    enable = true;
    extras = {
      lang.docker.enable = true;
    };
  };

  home.activation.createAwsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p ~/.aws
  '';

  home.sessionVariables = {
    GPG_TTY = "$(tty)";
  };

  home.sessionPath = [
    "/run/current-system/sw/bin"
    "$HOME/.nix-profile/bin"
    "$HOME/.local/bin"
  ];

  programs.home-manager.enable = true;
}
