# NixOS system configuration for the Framework laptop.
#
# Install steps: see ./INSTALL.md. Things to set before installing:
#   - the nixos-hardware module below must match your exact Framework model
#   - disko.nix: disk device and swap size
#   - system.stateVersion: set to the NixOS release you install from, then never change it
{
  config,
  lib,
  pkgs,
  inputs,
  self,
  username,
  ...
}:

# TODO, once the laptop is here (ideas from fzakaria/nix-home):
#
# - Version pins: pin kubectl / helm / flux to the cluster versions with
#   nixpkgs-multiverse (github:fzakaria/nixpkgs-multiverse), via its
#   NixOS/home-manager module: `multiverse.pins.kubectl = "1.xx.y";`.
#
# - Rewind VM (only on an AMD board): deterministic replay of flaky tests and
#   builds, e.g. the Tetragon detection tests. Add github:fzakaria/rewindvm as
#   an input and `programs.rewind = { enable = true; amdBranchCounterWorkaround
#   = true; systemFeature = "amd"; };` (see his machines/nyx/configuration.nix).
#   Adds rewindvm.cachix.org as a trusted binary cache; decide if that's OK.
#
# - Remote builds: offload big builds to another machine over SSH
#   (nix.buildMachines + an SSH key + trusted-users on the builder) if one
#   becomes available. His users/fmzakari/remote.nix shows the pattern.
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
    ../../modules/nixos/fprint-laptop-lid.nix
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
    # The initrd is systemd-based (the only kind since the scripted initrd was
    # removed in late 2026), which TPM2 LUKS unlock needs (disko.nix /
    # INSTALL.md). Setting boot.initrd.systemd.enable now fails evaluation.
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
    # Turn the reader off while docked with the lid closed (modules/nixos/fprint-laptop-lid.nix).
    disable-fingerprint-reader-on-laptop-lid.enable = true;
    # Populate /bin and /usr/bin on demand, so scripts with `#!/bin/bash` or
    # hardcoded /usr/bin/... paths (common in work repos) run on NixOS.
    envfs.enable = true;
    # Lets suspend/hibernate and lid handling work as expected.
    logind.settings.Login.HandleLidSwitch = "suspend";
  };

  users.users.${username} = {
    isNormalUser = true;
    description = "John Guillory";
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "video"
    ];
    shell = pkgs.zsh;
    # No password in the repo: set it once during install with
    #   nixos-enter --root /mnt -c 'passwd john.guillory'
  };
  programs.zsh.enable = true;

  # GPG for signed commits (work repos set gpgsign = true). The agent caches
  # the passphrase; pinentry-gnome3 prompts in a small window under Hyprland.
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-gnome3;
  };

  # Docker natively (no Docker Desktop VM).
  virtualisation.docker.enable = true;

  # nix-index (home/linux) provides command-not-found from a prebuilt database;
  # the NixOS default handler needs channels, which a flake setup doesn't have.
  programs.command-not-found.enable = false;

  # Lets prebuilt, non-Nix binaries (vendor CLIs, some VS Code extensions) run.
  programs.nix-ld.enable = true;

  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # trusted-users is left at its default (root only): a trusted user can
      # point Nix at any substituter or build hook, which the Nix manual calls
      # "essentially equivalent to giving that user root access". nh and sudo
      # rebuilds don't need it. Add the user back only for a remote builder.
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    # Deduplicate the store on a timer rather than on every build
    # (auto-optimise-store), which slows builds.
    optimise.automatic = true;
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
