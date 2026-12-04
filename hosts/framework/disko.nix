# Declarative disk layout: GPT, 1G EFI partition, and everything else in
# LUKS2 with btrfs subvolumes inside. Applied once, at install time, by
# disko (see INSTALL.md). WARNING: running disko wipes the disk.
{
  disko.devices.disk.main = {
    type = "disk";
    # Framework laptops use an NVMe drive; confirm with `lsblk` from the installer.
    device = "/dev/nvme0n1";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        luks = {
          size = "100%";
          content = {
            type = "luks";
            name = "cryptroot";
            settings = {
              allowDiscards = true;
              # Try the TPM first once it is enrolled (INSTALL.md); falls back to the passphrase.
              crypttabExtraOpts = [
                "tpm2-device=auto"
                "token-timeout=10"
              ];
            };
            content = {
              type = "btrfs";
              extraArgs = [ "-f" ];
              subvolumes = {
                "/root" = {
                  mountpoint = "/";
                  mountOptions = [
                    "compress=zstd"
                    "noatime"
                  ];
                };
                "/home" = {
                  mountpoint = "/home";
                  mountOptions = [
                    "compress=zstd"
                    "noatime"
                  ];
                };
                "/nix" = {
                  mountpoint = "/nix";
                  mountOptions = [
                    "compress=zstd"
                    "noatime"
                  ];
                };
                "/swap" = {
                  mountpoint = "/.swapvol";
                  # Set to at least your RAM size if you want hibernate.
                  swap.swapfile.size = "32G";
                };
              };
            };
          };
        };
      };
    };
  };
}
