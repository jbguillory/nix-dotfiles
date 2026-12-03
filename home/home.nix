# Shared home-manager config for every machine (macOS and NixOS).
# Platform-specific bits live in ./darwin.nix and ./linux/.
{ config, pkgs, lib, inputs, ... }:
{
  imports = [
    ./vscode/vscode.nix
    ./zsh/zsh.nix
    ./firefox/firefox.nix
    ./claude.nix
  ];

  home.username = "john.guillory";
  home.homeDirectory =
    if pkgs.stdenv.isDarwin then "/Users/${config.home.username}" else "/home/${config.home.username}";
  home.stateVersion = "23.05";
  home.packages = [];

  home.file = {
    ".config/zsh".source = ./zsh;
    ".config/atuin".source = ./atuin;
    ".config/kitty".source = ./kitty;
    ".zshenv".source = ./zsh/.zshenv;
    ".config/nix".source = ./nix;
    ".config/k9s".source = ./k9s;
    ".gitconfig".source = ./git/.gitconfig;
    ".gitignore".source = ./git/.gitignore;
    ".gitmessage".source = ./git/.gitmessage;
    "workspace/.gitconfig-2F".source = ./git/.gitconfig-2F;
    "workspace/.gitconfig-2Fgit".source = ./git/.gitconfig-2F;
  };

  programs.lazyvim = {
    enable = true;
    extras = {
      lang.docker.enable = true;
    };
  };

  home.activation.nixConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if ! grep -q "netrc-file" ~/.config/nix/nix.conf 2>/dev/null; then
      echo "netrc-file = ${config.home.homeDirectory}/.netrc" >> ~/.config/nix/nix.conf
    fi
  '';
  home.activation.createAwsDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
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
