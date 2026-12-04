# PLACEHOLDER until the laptop arrives. Replace this file during install with:
#   nixos-generate-config --no-filesystems --show-hardware-config > hosts/framework/hardware-configuration.nix
# (--no-filesystems because disko.nix owns the filesystems.)
# The values below are the usual ones for a Framework 13 AMD so the config
# evaluates before then.
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "thunderbolt"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-amd" ];

  networking.useDHCP = lib.mkDefault true;
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
