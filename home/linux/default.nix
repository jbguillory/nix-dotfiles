# NixOS-only home-manager config.
{ pkgs, ... }:
{
  imports = [
    ./hyprland.nix
    ../claude.nix
  ];

  home.packages =
    (import ../cli-packages.nix pkgs)
    ++ (with pkgs; [
      # GUI apps (the Mac's Homebrew casks)
      kitty
      google-chrome
      brave
      slack
      spotify
      discord
      obsidian
      bitwarden-desktop
      libreoffice
    ]);
}
