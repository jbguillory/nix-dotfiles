# NixOS Framework Laptop: Security Hardening, Reliability and Operations (as of Dec 2026)

Scope: Framework 13 (AMD 7040 / AMD AI 300 / Intel) or 16 dev workstation on nixpkgs-unstable, flake + nixos-hardware + disko, Hyprland, fprintd, home-manager. Research budget was limited (~15 tool calls); items without a source found are listed under Gaps.

## Boot and disk security: LUKS2 + TPM2/FIDO2, Secure Boot (lanzaboote), systemd initrd

### Takeaway
LUKS2 full-disk encryption is the standard disko layout for laptops. systemd stage-1 initrd became the NixOS default in 26.05, which is what makes `systemd-cryptenroll` TPM2/FIDO2 unlock work cleanly. Lanzaboote (v1.2.0, Sept 2026) is the de-facto Secure Boot route and is actively maintained, but the wiki still labels it "in development". TPM2 auto-unlock without a PIN can be bypassed by a fake-LUKS-header attack (Jan 2025), so the safe options are TPM2+PIN, FIDO2, or a passphrase. Bare TPM2 is not safe.

### Cited Findings
- NixOS 26.05 "Yarara" (released 30 May 2026): "Stage 1 (a.k.a. initrd) is now based on systemd by default". The scripted initrd is deprecated and scheduled for removal in 26.11. You can still opt out with `boot.initrd.systemd.enable = false`, but the notes discourage it — [NixOS release notes](https://nixos.org/manual/nixos/stable/release-notes); summarized by secondary sources [fosslinux](https://www.fosslinux.com/157356/nixos-26-05-yarara-adopts-systemd-stage-1-boot.htm), [jamesainslie.dev](https://jamesainslie.dev/blog/nixos-systemd-initrd-default) (secondary, not verified against the primary text)
- Migration pitfalls flagged by third-party guides: the LUKS root device path must match the mapper name, and `/dev/root` is gone — [jamesainslie.dev](https://jamesainslie.dev/blog/nixos-systemd-initrd-default) (secondary)
- For FIDO2 with the systemd initrd, set `boot.initrd.systemd.enable = true` and leave `boot.initrd.luks.fido2Support` false, because systemd handles FIDO2 itself — [NixOS Wiki: FIDO2 FDE](https://wiki.nixos.org/wiki/FIDO2_based_Full_Disk_Encryption_(FDE)_on_NixOS)
- Disko pattern: enroll with `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7` and add `tpm2-device=auto` / `fido2-device=auto` to the disko LUKS `crypttabExtraOpts`. Optional FIDO2 enrollment uses `--fido2-device=auto` with PIN and user-presence — [cvandesande/nixos-config](https://github.com/cvandesande/nixos-config); [Discourse: TPM2 LUKS unlock not working](https://discourse.nixos.org/t/tpm2-luks-unlock-not-working/52342) (also sets `boot.initrd.systemd.enableTpm2` and adds `tpm_tis` to the initrd modules)
- FIDO2 user-verification enrollment variant — [Discourse: FDE with systemd-cryptenroll fido2](https://discourse.nixos.org/t/fde-using-systemd-cryptenroll-with-fido2-key/47762)
- **TPM2 auto-unlock bypass (oddlama, 16 Jan 2025):** An attacker with brief physical access replaces the LUKS header with a fake one that has the same UUIDs. TPM unlock fails and falls back to a password prompt, the attacker's init boots with unchanged PCRs, and it asks the TPM to unseal the real key. Estimated time is under 10 minutes. The default Fedora and NixOS initrds don't verify LUKS identity, and PCR selection alone (0–7, 9, 14) does not prevent the attack — [oddlama](https://oddlama.org/blog/bypassing-disk-encryption-with-tpm2-unlock/)
  - Mitigations: `systemd-cryptenroll --tpm2-with-pin=yes` (author: makes you safe from this attack). Measure the volume key into PCR 15 (`tpm2-measure-pcr=yes`) and verify it before executing from disk; there is no off-the-shelf implementation, only a crude NixOS module. Prefer PCR 7 (+9/14) and avoid firmware-dependent PCRs 0/2, which break after BIOS updates. Sign kernel and initrd (UKI/lanzaboote), password-protect the emergency shell, and block kernel cmdline edits — [oddlama](https://oddlama.org/blog/bypassing-disk-encryption-with-tpm2-unlock/)
- Nixpkgs history: FIDO2/TPM2 token libraries and libfido2 must be in the initrd, otherwise unlock falls back to a password or crashes (fixed via nixpkgs PRs) — [PR #179823](https://github.com/NixOS/nixpkgs/pull/179823), [PR #189676](https://github.com/NixOS/nixpkgs/pull/189676)
- **Lanzaboote:** It has two parts: `lzbt` signs and installs to the ESP, and a UEFI `stub` loads kernel and initrd. It needs UEFI + systemd-boot (`bootctl status`). The wiki config is `boot.lanzaboote.enable = true; boot.lanzaboote.pkiBundle = "/var/lib/sbctl"; boot.loader.systemd-boot.enable = lib.mkForce false;` with keys from `sbctl create-keys`. The wiki still warns it is "still in development", works only on nixos-unstable, and supports only local key storage; PKCS#11/YubiKey and remote signing are planned. Unlike plain systemd-stub UKIs, it deduplicates kernel/initrd across generations. Wiki last edited 11 Oct 2026 — [NixOS Wiki: Lanzaboote](https://wiki.nixos.org/wiki/Lanzaboote)
- Lanzaboote releases: v1.0.0 (10 Dec, diffed against v0.4.3), v1.1.0 (22 Jun), v1.2.0 (26 Sep, latest). v0.4.2 fixed systemd v257 compatibility and generalized signing for future HSM backends. v0.4.0 added a TPM-measurement PoC. The releases page omits years, so the year mapping is inferred — [lanzaboote releases](https://github.com/nix-community/lanzaboote/releases); a mirror shows the 1.1.0→1.2.0 bump in late Sept 2026 — [server.pink mirror](https://server.pink/mirrors/lanzaboote)
- Since v1.0.0 the module can `autoGenerateKeys` + `autoEnrollKeys` (third-party guide; not confirmed on the releases page) — [irgendeinwer blog](https://irgendeinwer.github.io/blog/declarative-secure-boot-lanzaboote-nixos); [upstream enable-secure-boot doc](https://nix-community.github.io/lanzaboote/getting-started/enable-secure-boot.html)
- Lanzaboote has a troubleshooting entry for "No space left on device (os error 28)" on the ESP — [lanzaboote TROUBLESHOOTING.md](https://github.com/nix-community/lanzaboote/blob/master/docs/TROUBLESHOOTING.md)
- On Framework, Secure Boot must be disabled to install (F2 → "Administer Secure Boot") — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13). Framework fixed a Secure Boot bypass through older signed UEFI shells in newer BIOS, and the old shells are revoked via DBX — [framework.wiki AI 300](https://framework.wiki/docs/computers/laptop-13/amd-ryzen-ai-300/)

### Inferences
- Recommended stack: LUKS2 (disko) + systemd initrd (now the default) + lanzaboote + TPM2 **with PIN** bound to PCR 7. Keep a passphrase keyslot and a FIDO2 keyslot as backups. TPM-only unlock is convenient, but on a lost laptop it reduces FDE to "trust the initrd".
- PCR 7-only binding survives BIOS updates via fwupd, which matters on Framework where BIOS updates are frequent. Binding to PCR 0/2 would force re-enrollment after every BIOS update.
- Lanzaboote is widely used and on a 1.x major version, so it is reasonable for an experienced user on unstable. Keep the sbctl keys backed up and know how to disable Secure Boot in the firmware as a rescue path.

### Gaps
- I did not read the exact 26.05 release-note wording directly (the page is 700 KB); the claims rest on secondary summaries plus search snippets of the primary page.
- I found no source on `systemd-pcrlock` / signed PCR policy support in NixOS, or on the state of the lanzaboote measured-boot work in late 2026.
- Whether the disko LUKS module natively supports TPM2/FIDO2 enrollment at install time (vs post-install `systemd-cryptenroll`) is not confirmed.

## Filesystem choices, snapshots, impermanence, backups

### Takeaway
The common laptop pattern is LUKS → btrfs with subvolumes (`@root`, `@home`, `@nix`, `@persist`, `@swap`), using snapshots for local undo and restic or borg for off-machine backups. Impermanence is popular but optional: it adds discipline (all state is declared) at the cost of friction on a dev workstation. Snapshots are not backups, and NixOS rollback does not roll back data.

### Cited Findings
- Disko example: GPT, a vfat ESP, LUKS holding btrfs, and a post-create hook that takes a read-only `root-blank` snapshot so impermanence can be turned on later — [Maroka-chan disko btrfs_luks_impermanence.nix](https://github.com/Maroka-chan/NixOS-config/blob/master/modules/disko/btrfs_luks_impermanence.nix)
- "Erase your darlings" on encrypted btrfs restores `/` from a blank snapshot on each boot (via initrd script or systemd rollback service) — [notashelf: FDE and Impermanence](https://notashelf.dev/posts/impermanence); [tiredofit notes](https://notes.tiredofit.ca/books/linux/page/installing-nixos-encrypted-btrfs-impermanance); [Discourse: impermanence with disko+luks+btrfs](https://discourse.nixos.org/t/setting-up-impermanence-with-disko-and-luks-with-btrfs-and-also-nuking-everything-on-reboot/69423); [nix-book encrypted impermanence](https://saylesss88.github.io/installation/enc/encrypted_impermanence.html)
- Snapshots share the disk, so a disk failure loses them with the data. NixOS rollback does not restore mutable data such as `/var/lib/docker` or `/srv`, and restic covers that — [FelipeMalacarne/nix-config #29](https://github.com/FelipeMalacarne/nix-config/issues/29)
- `services.restic.backups.<name>` with `backupPrepareCommand` / `backupCleanupCommand` to create and remove a read-only btrfs snapshot for atomic backups (restic has no native btrfs snapshot support). The restic systemd unit may need `HOME` set to find SSH keys — [Discourse: restic + btrfs snapshots best practice](https://discourse.nixos.org/t/best-practices-for-configuring-automated-backups-with-restic-and-btrfs-snapshots/76830)
- Impermanence first, then restic: with all state in one persisted location, the backup scope is simple — [codewitchbella (2024)](https://codewitchbella.com/blog/2024-nixos-automated-backup)

### Inferences
- For a dev laptop, btrfs + snapper/btrbk hourly snapshots of `@home`, plus restic to off-machine storage, gives most of the recoverability benefit. Impermanence is worth it only if you want to enforce declarative state. Its costs are browser profiles, IDE caches, `~/.local/share` sprawl, and debugging "where did my file go" after reboot. A middle ground is root-only impermanence with a persistent `/home`.
- ext4 is simpler but loses cheap snapshots. ZFS adds out-of-tree kernel module coupling, which conflicts with tracking the latest kernel (recommended on Framework AI 300, see below).

### Gaps
- I found no authoritative snapper vs btrbk comparison on NixOS in 2025–26, and no numbers on the btrfs vs ZFS vs ext4 trade-off.
- I did not check the borgbackup NixOS module (`services.borgbackup.jobs`) in detail.

## Hardening: hardened profile, firewall, sudo/run0, AppArmor, kernel, USBGuard, auto-updates, fwupd

### Takeaway
`profiles/hardened` was **removed in NixOS 26.05**, along with the unmaintained `linux_hardened` kernel. Current practice is targeted hardening instead: the default firewall, sudo-rs or run0, selective sysctls, fwupd firmware updates, and the latest kernel for Framework hardware support. AppArmor on NixOS has few profiles.

### Cited Findings
- 26.05 release notes: "profiles/hardened has been removed", listed under backward incompatibilities. The given reason is that the `linux_hardened` kernel was dropped for lack of maintenance. The module is now a removed-option stub — [NixOS release notes](https://nixos.org/manual/nixos/stable/release-notes); [hardened.nix stub](https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/profiles/hardened.nix); [clan.lol 26.05 notes](https://clan.lol/docs/unstable/releases/26-05)
- The deprecation debate (Discourse, Apr 2025, PR #383438): the profile was "not in a good state" and could break browser sandboxing by disabling unprivileged user namespaces, which may lower desktop security. The hardened kernel patchset assumes a full MAC system that NixOS lacks, and it was updated slowly. Stale settings such as BPF JIT were cited, and the profile was a "grab bag" with no clear baseline. io_uring disabling is a trade-off (Google and RHEL disable it). Scudo broke at least one service. Counterpoints were that it is a useful opinionated starting point and is cheap to keep — [Discourse: Proposal to deprecate hardened profile](https://discourse.nixos.org/t/proposal-to-deprecate-the-hardened-profile/63081)
- run0 is not SUID; it asks the systemd service manager to run the command as the target UID. On NixOS, `security.run0.enableSudoAlias` cannot be enabled together with `security.sudo` or `security.sudo-rs` — [nixpkgs run0.nix (release-26.05)](https://github.com/NixOS/nixpkgs/blob/release-26.05/nixos/modules/security/run0.nix); [nix-book hardening](https://saylesss88.github.io/nix/hardening_NixOS.html)
- sudo-rs (`security.sudo-rs.enable = true`) is a memory-safe sudo, audited in Aug 2023 and Aug 2025 — [sudo-rs repo](https://github.com/trifectatechfoundation/sudo-rs); CVE-2025-64170 has been patched — [nix-book hardening](https://saylesss88.github.io/nix/hardening_NixOS.html)
- AppArmor on NixOS is "somewhat experimental", with only a few NixOS-adapted profiles — [nix-book hardening](https://saylesss88.github.io/nix/hardening_NixOS.html); module source: [apparmor.nix](https://github.com/NixOS/nixpkgs/blob/ccb9c0e53779ec8995d22b26cbc792ad13f8d503/nixos/modules/security/apparmor.nix)
- Older but still-referenced workstation hardening walkthrough — [Solene: Harden your NixOS workstation (2022)](https://dataswamp.org/~solene/2022-01-13-nixos-hardened.html)
- Kernel on Framework 13 AI 300: minimum 6.12, recommended 6.14+, latest stable (6.17+) best. `linux-lts` lacks the Strix Point stability patches — [framework.wiki AI 300](https://framework.wiki/docs/computers/laptop-13/amd-ryzen-ai-300/). The NixOS wiki says AI 300 needs an installer with Linux 6.12+ (NixOS 25.05 or unstable). One user on Intel Core Ultra S1 needed a newer kernel (`linuxPackages_6_14`) for brightness control and power use — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13)
- fwupd: `services.fwupd.enable = true;` then `fwupdmgr update` — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13). Framework 16 7040 BIOS is on LVFS (per nixos-hardware) — [nixos-hardware FW16](https://www.github.com/NixOS/nixos-hardware/blob/master/framework/16-inch/7040-amd). FW16 BIOS 4.05 (stable 15 Jul 2026) requires fwupd ≥ 2.0.16 because of a concurrent keyboard firmware update. The sequence is `fwupdmgr refresh --force; get-updates; update` with the charger attached — [FW16 BIOS 4.05 release](https://community.frame.work/t/framework-laptop-16-ryzen-7040-bios-4-05-release-stable/83533.md); [Unable to update BIOS through LVFS](https://community.frame.work/t/unable-to-update-bios-through-lvfs/79344). The FW13 7040 knowledge base page lists a BIOS update via LVFS — [FW13 7040 BIOS releases](https://knowledgebase.frame.work/framework-laptop-bios-and-driver-releases-amd-ryzen-7040-series-r1rXGVL16); fingerprint reader firmware also comes via LVFS — [Framework community: fingerprint LVFS](https://community.frame.work/t/update-for-the-fingerprint-reader-in-lvfs-testing/47086); general procedure — [Framework KB: Updating BIOS on Linux](https://knowledgebase.frame.work/updating-bios-on-linux-Hk4pROTn)
- Latest FW13 AI 300 BIOS is 4.02 (16 Jun 2026), with reported SMU hangs and an EC watchdog reset on headphone unplug. BIOS 3.05 (14 Nov 2025) added UCSI 2.0, and 3.04 (11 Jul 2025) added charge limiting with a 5% float — [framework.wiki AI 300](https://framework.wiki/docs/computers/laptop-13/amd-ryzen-ai-300/)

### Inferences
- Replacement for the hardened profile: keep `networking.firewall.enable` (on by default) with no open ports, use sudo-rs or run0, add a password-protected emergency shell and `boot.loader.systemd-boot.editor = false` (needed for the TPM attack mitigation), enable fwupd, and add a few targeted sysctls. Don't disable unprivileged user namespaces, because that breaks browser and Flatpak sandboxes.
- Avoid the LTS kernel on recent Framework AMD hardware. `pkgs.linuxPackages_latest` fits unstable, but pin it if an out-of-tree module (ZFS, v4l2loopback) is needed.
- On BIOS updates via fwupd: with lanzaboote and TPM2 bound to PCR 7, expect no re-enrollment unless the Secure Boot db changes. Before updating, check the BIOS problem pages; AI 300 BIOS 4.02 has open regressions.
- `system.autoUpgrade` is questionable on a flake-based laptop on unstable. A better pattern is CI or a manual `nix flake update` and rebuild, with rollback available.

### Gaps
- No source collected for USBGuard on NixOS (`services.usbguard`), its usability on a laptop with expansion cards, or the current firewall backend (nftables default status).
- No source for `system.autoUpgrade` best practices with flakes in 2026.
- I did not confirm the latest FW13 7040 BIOS version on LVFS as of Dec 2026 (3.09 was posted May 2025 — [BIOS 3.09](https://community.frame.work/t/framework-laptop-13-ryzen-7040-bios-3-09-release/68601.md)).

## Framework-specific: nixos-hardware modules, power management, suspend, fingerprint, known issues

### Takeaway
Import the exact nixos-hardware module for your board. On AMD it already enables power-profiles-daemon (preferred over TLP), disables PSR, and adds suspend workarounds. Suspend reliability on AI 300 depends on the kernel and BIOS, and the MT7925 Wi-Fi card remains the main pain point in 2026.

### Cited Findings
- nixos-hardware flake modules: `framework-amd-ai-300-series`, `framework-13-7040-amd`, `framework-13th-gen-intel`, `framework-12th-gen-intel`, `framework-11th-gen-intel`. No Intel Core Ultra S1 module is listed. Wiki last edited 9 Nov 2026 and marked Incomplete — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13)
- `framework/13-inch/common/amd.nix` imports the common AMD cpu, pstate and gpu modules. It sets `hardware.amdgpu.dcDebugMask.disablePsr = mkDefault true` (PSR hangs), adds `rtc_cmos.use_acpi_alarm=1` only for kernels < 6.8 (suspend-then-hibernate), and sets `services.power-profiles-daemon.enable = mkDefault true` ("AMD has better battery life with PPD over TLP") — [nixos-hardware amd.nix](https://github.com/NixOS/nixos-hardware/blob/master/framework/13-inch/common/amd.nix)
- On AMD 7040, prefer power-profiles-daemon over TLP. If standby draw is several watts, update the BIOS to ≥ 3.05 — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13)
- The suspend-then-hibernate early wake (after 5 min) was fixed in Linux 6.8-rc1 — [tlvince FW13 7640U notes](https://github.com/tlvince/framework-laptop-13-amd-7640u). `nvme.noacpi=1` caused freezes on wake for one user — [Framework community NixOS thread](https://community.frame.work/t/nixos-on-framework-laptop-13/31426?page=8)
- AI 300 suspend freezes have several causes: amdgpu MES failures after resume, Infinity Fabric sync floods, and kernel regressions. `pm_async=0` helps (community A/B testing). The official workaround for freezes is `amdgpu.dcdebugmask=0x610` (disables PSR and Panel Replay). The Framework-recommended Mushkin 2×48 GB CL40 kit breaks suspend; Crucial CL46 works. Other issues: USB-C UCSI `GET_CABLE_PROPERTY failed` on 6.9+, USB-A cards dropping after sleep, external monitors not lighting after suspend hotplug, and charge-limit microcycling on AC — [framework.wiki AI 300](https://framework.wiki/docs/computers/laptop-13/amd-ryzen-ai-300/); [AI 300 won't resume thread](https://community.frame.work/t/framework-13-ai-300-series-wont-resume-most-of-the-time/72695)
- The MT7925 (RZ717) Wi-Fi card is an open known issue. Reports include kernel patches for hangs at power transitions, a multicast bug in 6.14.3/6.14.4, suspend failure `mt7925e ... PM: failed to suspend async: error -110` (possibly fixed in 6.15), and the card vanishing with `pcie_aspm.policy=powersupersave` until a full power-off — [Issues with MT7925](https://community.frame.work/t/issues-with-mediatek-mt7925-rz717-wi-fi-card/75815?page=2); [MT7925 ASPM powersupersave](https://community.frame.work/t/framework-13-amd-ryzen-ai-300-mt7925-wifi-disappears-with-pcie-aspm-policy-powersupersave-survives-reboot-only-cleared-by-a-full-power-off/83690); [AI 300 wireless PSA](https://community.frame.work/t/framework-laptop-13-amd-ryzen-ai-300-series-wireless-psa/68181?page=3); user write-up — [mdleom (Dec 2025)](https://mdleom.com/blog/2025/12/13/framework-laptop/)
- Fingerprint: on FW16, `services.fprintd.enable` + `fprintd-enroll` is sufficient — [FW16 NixOS thread](https://community.frame.work/t/nixos-on-the-framework-laptop-16/46743). The reader may not register until its firmware is updated via LVFS — [Framework NixOS self-help thread](https://community.frame.work/t/framework-nixos-linux-users-self-help-firmware-fingerprint-discussion/46565); one user had graphical login fail with fprintd and fixed it by disabling fprintd — same thread. FW13 13th-gen Intel fingerprint notes are in the nixos-hardware README — [NixOS Wiki: Framework 13](https://wiki.nixos.org/wiki/Hardware/Framework/Laptop_13)
- Overheating reports on FW13 under NixOS — [Discourse: FW13 overheating](https://discourse.nixos.org/t/framework-laptop-13-overheating/66784)

### Inferences
- Use power-profiles-daemon on AMD and don't stack TLP or auto-cpufreq on top (they conflict with PPD). On Intel, PPD is also the default choice. TLP only makes sense if you need knobs PPD lacks.
- For fprintd with the lid closed (the user's custom fix): the known pain is PAM trying fingerprint first and blocking the password prompt. Keep the password path available for the greeter, the lock screen, and sudo/run0.
- Set `boot.kernelPackages = pkgs.linuxPackages_latest` on AI 300. Keep `amdgpu.dcdebugmask` and `pm_async=0` ready as fallbacks if freezes appear.

### Gaps
- No NixOS-specific source on hibernate (swapfile on btrfs + `resume_offset` inside LUKS) or on Framework 16 issues in 2026.
- No 2026 data comparing PPD vs TLP vs auto-cpufreq on Intel Framework boards.

## Desktop / Hyprland on NixOS

### Takeaway
Use the NixOS module `programs.hyprland.enable = true; programs.hyprland.withUWSM = true;`, which is recommended since 24.11. Let it pull in `xdg-desktop-portal-hyprland`. If home-manager also configures Hyprland, disable HM's systemd integration to avoid conflicting with UWSM.

### Cited Findings
- NixOS 24.11 added UWSM launch support. `programs.hyprland.withUWSM = true` is "recommended for most users" because it integrates with systemd — [NixOS Wiki: Hyprland](https://wiki.nixos.org/wiki/Hyprland)
- UWSM wraps compositors in systemd units (`programs.uwsm`). With the home-manager Hyprland module, set `wayland.windowManager.hyprland.systemd.enable = false` — [NixOS Wiki: UWSM](https://wiki.nixos.org/wiki/UWSM)
- The NixOS module handles polkit, xdg-desktop-portal-hyprland, graphics, fonts, dconf and xwayland — [Hyprland wiki: Hyprland on NixOS](https://wiki.hypr.land/0.52.0/nix/Hyprland-on-NixOS)
- Put env vars in `~/.config/uwsm/env` and `env-hyprland`, not in hyprland.conf; uwsm sets the XDG vars — [Hyprland wiki: UWSM](https://wiki.hypr.land/useful-utilities/uwsm/)
- Pitfalls: a "Hyprland was started without start-hyprland..." error with withUWSM — [hyprwm discussion #12661](https://github.com/hyprwm/Hyprland/discussions/12661); portals broke after the 0.54.3 → 0.55.2 update, worked around by installing portals only through HM — [Discourse](https://discourse.nixos.org/t/portals-dont-work-on-hyprland-after-update-to-0-55-2-from-0-54-3/77816); empty screenshare list — [Discourse](https://discourse.nixos.org/t/wayland-screensharing-screens-windows-list-empty/58984); HM setup notes — [Hyprland wiki: HM](https://wiki.hypr.land/0.53.0/nix/Hyprland-on-Home-Manager)

### Inferences
- Install portals in only one place (either NixOS or HM, not both) and keep the Hyprland package and portal versions in sync. A mismatch between the flake input and nixpkgs is a common source of breakage.

### Gaps
- Hyprland version sources span 0.50–0.55, so the exact current guidance on `start-hyprland` vs UWSM is unclear.

## Operational habits: GC, generations, rollback, rescue, reinstall

### Takeaway
Cap boot entries with `boot.loader.systemd-boot.configurationLimit` (or the lanzaboote equivalent) and run GC with an explicit age or count, because `nix.gc.automatic` alone deletes no generations. Clean the ESP through GC and rebuild, never by hand. Keep a live USB and a disko + nixos-anywhere reinstall path documented in the repo.

### Cited Findings
- `configurationLimit` caps the number of generations in the boot menu and prevents the ESP from filling up — [MyNixOS option](https://mynixos.com/nixpkgs/option/boot.loader.systemd-boot.configurationLimit)
- `nix.gc.automatic = true` alone doesn't add `--delete-older-than`, so set `nix.gc.options` — [Discourse: No space left on /boot](https://discourse.nixos.org/t/no-space-left-on-boot/24019)
- Full-ESP recovery: delete old generations, run `nix-collect-garbage --delete-older-than <N>`, then `nixos-rebuild boot`/`switch`, which re-syncs the ESP. Files deleted by hand from `/boot/EFI/nixos` and `/boot/loader/entries` are recreated on rebuild. `nixos-rebuild switch --install-bootloader` reinstalls the bootloader — [Discourse: No space left on /boot](https://discourse.nixos.org/t/no-space-left-on-boot/24019); [Boot partition too small](https://discourse.nixos.org/t/boot-partition-is-too-small-and-becoming-full/32194); [Failed to install bootloader](https://discourse.nixos.org/t/failed-to-install-bootloader-on-nixos-rebuild-switch/68343)
- `nh clean all -k3` keeps 3 generations — [Discourse: Can't rebuild system](https://discourse.nixos.org/t/cant-rebuild-system/74485); deleting generations walkthrough (Jan 2026) — [paulxicao](https://paulxicao.github.io/linux/nixos/2026/01/27/nixos-deleting-generations.html)
- Rescue via chroot when the graphical session hangs — [Discourse: hangs at loading graphical session, chroot fails](https://discourse.nixos.org/t/system-hangs-at-loading-graphical-session-chroot-fails/81054)

### Inferences
- Suggested settings: `configurationLimit = 10–20`, `nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; }` (or `programs.nh.clean`), and `nix.optimise.automatic = true`. Size the ESP at ≥ 1 GB in disko; lanzaboote's dedup helps but kernels are large.
- Rescue ladder: (1) choose an older generation in the systemd-boot menu, then `nixos-rebuild switch --rollback` or fix the flake; (2) boot a NixOS live USB, `cryptsetup open`, mount the subvolumes (disko can do this with `disko --mode mount`), `nixos-enter`, and rebuild; (3) reinstall from the flake with disko or nixos-anywhere and restore `/home` from restic. With lanzaboote, the live USB needs either Secure Boot temporarily disabled or a Microsoft-signed shim; plan for this.
- Keep LUKS header backups (`cryptsetup luksHeaderBackup`) and sbctl keys in the off-machine backup.

### Gaps
- No source collected for nixos-anywhere reinstall workflow on laptops, `disko --mode mount` rescue usage, or whether the official NixOS ISO boots with Secure Boot enabled in 2026.
- No source for `programs.nh.clean` option semantics.
