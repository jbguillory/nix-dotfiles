# NixOS system configuration for the Framework laptop.
#
# Install steps: see ./INSTALL.md. Things to set before installing:
#   - the nixos-hardware module below must match your exact Framework model
#   - disko.nix: disk device and swap size
#   - system.stateVersion: set to the NixOS release you install from, then never change it
{ config, lib, pkgs, inputs, self, username, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    inputs.disko.nixosModules.disko
    # Pick the module for your board, e.g.:
    #   framework-13-7040-amd   (Ryzen 7040, what fzakaria runs)
    #   framework-amd-ai-300-series
    #   framework-13th-gen-intel / framework-intel-core-ultra-series1
    #   framework-16-7040-amd
    # Full list: https://github.com/NixOS/nixos-hardware/tree/master/framework
    inputs.nixos-hardware.nixosModules.framework-13-7040-amd
    ../../modules/nixos/hyprland.nix
  ];

  networking.hostName = "framework";
  networking.networkmanager.enable = true;
  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        # Keep the ESP from filling up with old kernels (fzakaria hit ENOSPC on rebuilds).
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
    };
    # Newer kernels matter on Framework for suspend, power and the AMD GPU.
    kernelPackages = pkgs.linuxPackages_latest;
    # systemd in the initrd is required for TPM2 LUKS unlock (see disko.nix / INSTALL.md).
    initrd.systemd.enable = true;
  };

  hardware = {
    enableRedistributableFirmware = true;
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  services = {
    # Framework ships BIOS / firmware updates through LVFS.
    fwupd.enable = true;
    fprintd.enable = true;
    # Lets suspend/hibernate and lid handling work as expected.
    logind.settings.Login.HandleLidSwitch = "suspend";
  };

  users.users.${username} = {
    isNormalUser = true;
    description = "John Guillory";
    extraGroups = [ "wheel" "networkmanager" "docker" "video" ];
    shell = pkgs.zsh;
    # No password in the repo: set it once during install with
    #   nixos-enter --root /mnt -c 'passwd john.guillory'
  };
  programs.zsh.enable = true;

  # Docker natively (no Docker Desktop VM).
  virtualisation.docker.enable = true;

  # Lets prebuilt, non-Nix binaries (vendor CLIs, some VS Code extensions) run.
  programs.nix-ld.enable = true;

  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      trusted-users = [ "root" username ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  environment.systemPackages = with pkgs; [
    git
    vim
    sbctl # Secure Boot key management (lanzaboote step in INSTALL.md)
  ];

  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Set this to the release of the installer ISO you install from, then never change it.
  system.stateVersion = "26.11";
}
