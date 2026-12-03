# Installing NixOS on the Framework

## Before it arrives

1. In `default.nix`, set the `nixos-hardware` module to your exact board.
2. In `disko.nix`, set the swap size to at least your RAM if you want hibernate.
3. Push this branch so the installer can clone it.
4. Check with IT that a NixOS laptop is allowed on work systems (MDM, Appgate posture checks).

## Install

Boot the NixOS 26.11 installer from USB. Secure Boot must be **off** in the
BIOS for now. Connect to Wi-Fi with `nmtui`.

```sh
git clone https://github.com/jbguillory/nix-dotfiles ~/dots
cd ~/dots && git switch framework-nixos

# Confirm the disk name matches disko.nix (usually nvme0n1).
lsblk

# WIPES THE DISK. Creates the partitions, LUKS (asks for a passphrase) and btrfs, and mounts them at /mnt.
sudo nix --experimental-features "nix-command flakes" \
  run github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake .#framework

# Replace the placeholder hardware config with the real one (filesystems are owned by disko).
sudo nixos-generate-config --no-filesystems --show-hardware-config \
  > hosts/framework/hardware-configuration.nix
git add -A

sudo nixos-install --flake .#framework
# If this fails fetching code.il2.gamewarden.io (2fctl, used only by the Mac config),
# put a GitLab token in /root/.netrc and re-run with: --option netrc-file /root/.netrc
sudo nixos-enter --root /mnt -c 'passwd john.guillory'

# Keep the repo on the new system.
sudo mkdir -p /mnt/home/john.guillory/personal
sudo cp -r ~/dots /mnt/home/john.guillory/personal/nix-dotfiles
sudo nixos-enter --root /mnt -c 'chown -R john.guillory:users /home/john.guillory/personal'
reboot
```

At the login screen, pick the Hyprland session. GNOME is there as a fallback.

## After the first boot

1. `hyprctl configerrors`: fix any option that changed name in a newer Hyprland.
2. Test screen sharing in Slack and Meet, and docking to an external monitor.
3. Copy the work-only gitflow data from the Mac. It holds the team label,
   commit-scope rule and tracked issues, and is deliberately not in this repo:
   `scp -r <mac>:.local/state/gitflow ~/.local/state/`
4. Rebuild from now on with
   `sudo nixos-rebuild switch --flake ~/personal/nix-dotfiles#framework`.

## Secure Boot, then TPM unlock (do these in order)

TPM auto-unlock without Secure Boot doesn't protect much, so turn on Secure
Boot first.

1. **Secure Boot with lanzaboote.** This is a separate change to this repo:
   - add the `lanzaboote` input;
   - replace `boot.loader.systemd-boot` with `boot.lanzaboote`;
   - run `sudo sbctl create-keys`;
   - rebuild;
   - put the BIOS in Setup Mode;
   - run `sudo sbctl enroll-keys --microsoft`;
   - reboot and turn Secure Boot on.

   See https://github.com/nix-community/lanzaboote/blob/master/docs/QUICK_START.md
2. **TPM unlock**, so the disk unlocks at boot without typing the passphrase:
   ```sh
   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p2
   ```
   The passphrase keeps working as a fallback.
