# NixOS-only home-manager config.
{ pkgs, inputs, ... }:
{
  imports = [
    ./hyprland.nix
    ./git.nix
    ../claude.nix
    inputs.nix-index-database.homeModules.nix-index
  ];

  # `, <cmd>` runs any nixpkgs tool without installing it; unknown commands
  # print which package provides them. Database is prebuilt, no local indexing.
  programs.nix-index-database.comma.enable = true;
  programs.nix-index.enable = true;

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
