# Installing NixOS on the Framework

## Before it arrives

Gather these first. Current values are in brackets.

1. **Exact model** (13, 12 or 16; AMD 7040, AMD AI 300 or Intel). In
   `default.nix`, set the `nixos-hardware` module to match
   [framework-13-7040-amd].
2. **RAM size.** In `disko.nix`, set the swap size to at least your RAM if you
   want hibernate [32G].
3. **Installer version.** `system.stateVersion` in `default.nix` must match the
   NixOS release on the USB stick [26.11]. Set it once; never change it later.
4. **Time zone** in `default.nix` [America/New_York].
5. Pick a **disk passphrase** (typed at every boot until TPM unlock is set up)
   and a **user password**.
6. Note your **GPG key ID** on the Mac (`gpg --list-secret-keys`); you need it
   to move the key.
7. Commit and push to `main`: the installer clones the repo from GitHub.
8. Check with IT that a NixOS laptop is allowed on work systems (MDM or endpoint
   requirements). No Appgate client is installed on the Framework.

## Install

Boot the NixOS 26.11 installer from USB. Secure Boot must be **off** in the
BIOS for now. Connect to Wi-Fi with `nmtui`.

```sh
git clone https://github.com/jbguillory/nix-dotfiles ~/dots
cd ~/dots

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
sudo nixos-enter --root /mnt -c 'passwd john.guillory'

# Keep the repo on the new system.
sudo mkdir -p /mnt/home/john.guillory/personal
sudo cp -r ~/dots /mnt/home/john.guillory/personal/nix-dotfiles
sudo nixos-enter --root /mnt -c 'chown -R john.guillory:users /home/john.guillory/personal'
reboot
```

At the login screen, pick the Hyprland session. GNOME is there as a fallback.

## After the first boot

Work through the **Local, untracked files** checklist in the repo README
(leak guard, work aliases, GPG key, gitflow state, ...). The steps below
cover the Framework-specific parts.

1. `hyprctl configerrors`: fix any option that changed name in a newer Hyprland.
2. Test screen sharing in Slack and Meet, and docking to an external monitor.
3. Copy the work-only gitflow data from the Mac. It holds the team label,
   commit-scope rule and tracked issues, and is deliberately not in this repo:
   `scp -r <mac>:.local/state/gitflow ~/.local/state/`
4. Move your GPG signing key (work repos sign every commit). On the Mac:
   `gpg --export-secret-keys --armor <key-id> > key.asc`, copy it over
   (not by email or chat), then on the Framework `gpg --import key.asc`,
   `gpg --edit-key <key-id>` and `trust` it, and delete `key.asc` on both.
5. Optional: copy your shell history, `~/.local/share/atuin/history.db`.
6. Check the fingerprint reader's USB port with `lsusb -t` (look for Goodix
   27c6). `modules/nixos/fprint-laptop-lid.nix` assumes `1-4`, the port on the
   Framework 13 AMD; change `usbPort` if yours differs.
7. Rebuild from now on with `nh os switch` (alias `rb`), which shows a package
   diff before switching. The plain equivalent is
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
2. **TPM unlock with a PIN**, so the disk unlocks at boot with a short PIN
   instead of the long passphrase:
   ```sh
   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/nvme0n1p2
   ```
   Don't enroll TPM without a PIN: with physical access, TPM-only unlock can be
   bypassed in minutes by swapping in a fake LUKS header, whatever PCRs you
   bind (https://oddlama.org/blog/bypassing-disk-encryption-with-tpm2-unlock/).
   Binding only PCR 7 (Secure Boot state) keeps unlock working across BIOS
   updates. The passphrase keeps working as a fallback.
3. **Back up the recovery material** somewhere off the laptop (password
   manager or an encrypted USB stick), never in this repo:
   - the LUKS header: `sudo cryptsetup luksHeaderBackup /dev/nvme0n1p2 --header-backup-file luks-header.img`
   - the Secure Boot keys: `/var/lib/sbctl`
