# CI, linting, testing, dependency updates and supply-chain safety for a personal NixOS flake (2025–2026)

Scope note: the target is one GitHub-hosted public repo with one laptop host on nixpkgs-unstable plus home-manager. Today it runs nixfmt --check, `nix eval` of toplevel drvPath, `nix build --dry-run`, nix-auto-follow, a grep-based leak check and a pre-push hook. Research done December 2026. Many tool READMEs do not list version numbers on the fetched page; where that happened it is noted.

## Formatting and linting (nixfmt, treefmt-nix, statix, deadnix, nixf, pre-commit, `nix flake check`)

### Takeaway
nixfmt is the official, stable Nix formatter (RFC 166). As of Nixpkgs 25.11 it is `pkgs.nixfmt`, and `nixfmt-rfc-style` is a deprecated alias. The usual pattern is treefmt-nix, which exports both `formatter` (for `nix fmt`) and a `checks` derivation, run with `nix flake check` in CI. Add deadnix, and statix or nixf-tidy, for linting. git-hooks.nix is optional local glue, but its sandboxed flake check duplicates treefmt's unless you disable one of them.

### Cited Findings
- nixfmt "is the official formatter for Nix language code". It was "originally developed by Serokell and later donated to become an official Nix project with the acceptance of RFC 166", and is "maintained by the Nix formatting team", with the format spec in `standard.md`. — [NixOS/nixfmt README](https://github.com/NixOS/nixfmt)
- Nixpkgs 25.11 release notes: the official formatter is now `pkgs.nixfmt`, which deprecates the temporary `pkgs.nixfmt-rfc-style` attribute, and the old classic formatter moved to `pkgs.nixfmt-classic`. — [Nixpkgs 25.11 release notes (mirror)](https://tangled.org/pyrox.dev/nixpkgs/blob/master/doc/release-notes/rl-2511.section.md); [Nixpkgs manual release notes](https://nixos.org/manual/nixpkgs/stable/release-notes.html)
- nixfmt went from "unstable" to 1.0.0 in Nixpkgs PR #425068. — [commit "nixfmt[-rfc-style]: unstable -> 1.0.0 (#425068)"](https://code.fizz.buzz/talexander/nixpkgs/commit/78790dabd953efc38649aab92ed8da1d2616f652)
- A treewide commit that dropped the `nixfmt-rfc-style` alias was reverted, so the alias still existed for a while. Prefer `nixfmt` in new configs. — [revert commit](https://tangled.org/pyrox.dev/nixpkgs/commit/e7221c7ce4d2fe50038713cccae972abc5f4afd3?diff=split)
- `nix fmt` is still marked experimental. The nixfmt README recommends setting the flake `formatter` output to `nixfmt-tree`, a treefmt instance preconfigured for nixfmt, and notes treefmt-nix has native nixfmt support. — [NixOS/nixfmt README](https://github.com/NixOS/nixfmt)
- treefmt-nix's `evalModule` evaluates a `treefmt.nix` across systems. It exports a `formatter` for `nix fmt` and a `checks` entry so `nix flake check` verifies formatting in CI. — [numtide/treefmt-nix README](https://raw.githubusercontent.com/numtide/treefmt-nix/main/README.md)
- git-hooks.nix (formerly pre-commit-hooks.nix, cachix) runs hooks in the Nix sandbox during `nix flake check`. The sandbox has no network and cannot modify files, so auto-fixing formatters there only check. statix and deadnix are built-in hooks. — [cachix/git-hooks.nix](https://github.com/cachix/git-hooks.nix)
- Running both treefmt-nix and git-hooks.nix causes duplicate format checks. One user disabled the git-hooks flake check with `pre-commit.check.enable = false`. — [Discourse: Integrating crane with treefmt-nix and git-hooks-nix](https://discourse.nixos.org/t/integrating-crane-with-treefmt-nix-and-git-hooks-nix/79393)
- deadnix finds unused bindings and lambda arguments and is actively released (1.3.x on docs.rs). — [deadnix on docs.rs](https://docs.rs/crate/deadnix/latest); [astro/deadnix](https://github.com/astro/deadnix)
- statix (anti-pattern lints with auto-fix) appears to have a fork split. The README mentions a Molybdenum Software fork that wants to merge back, and the repo is also mirrored elsewhere, so the canonical upstream is unclear. — [statix readme](https://raw.githubusercontent.com/nerdypepper/statix/master/readme.md); [tangled mirror](https://tangled.org/oppi.li/statix)
- nixf-tidy, the linter CLI from the nixd language server, was added to Nixpkgs' own PR checking workflows. Its output matches nixd's editor diagnostics. Early versions did not flag unused variables, so deadnix is still complementary. — [Discourse: We added a linter to Nixpkgs checking workflows](https://discourse.nixos.org/t/we-added-a-linter-to-nixpkgs-checking-workflows/49722); [Discourse: nixf-tidy alpha GitHub Actions](https://discourse.nixos.org/t/nixf-tidy-static-linter-for-your-nix-code-alpha-github-actions/44040.md)
- An example flake puts all checks in `nix flake check`: yamllint, check-json, deadnix, flake-checker, nil and statix hooks. — [forgejo.mit.edu commit](https://forgejo.mit.edu/ananthv/macgregor/commit/03fa4b823c4ccbd99f79462ef2a2b33bf7cfe269)

### Inferences
- For this repo: replace the bare `nixfmt --check` step with treefmt-nix, with nixfmt, deadnix and statix (or nixf-tidy) enabled. Export `formatter` and `checks.<system>.formatting`, and have CI run `nix flake check`. That gives one command locally and in CI, and `nix fmt` fixes in place.
- Add `checks.<system>.toplevel = self.nixosConfigurations.<host>.config.system.build.toplevel` (or rely on `nix flake check`, which evaluates nixosConfigurations). Then the existing eval and dry-run steps fold into `nix flake check`. A full build of a desktop closure on free runners is slow but feasible with a binary cache.
- git-hooks.nix or lefthook are local conveniences. With treefmt-nix as the check, a simple pre-commit hook running `nix fmt` (or treefmt's `--fail-on-change`) is enough. Use git-hooks.nix only if you also want its devShell `shellHook` installer.

### Gaps
- No fetched source gave current version numbers for treefmt-nix, git-hooks.nix or nixd/nixf-tidy, or confirmed whether statix's main repo is still maintained.
- lefthook vs git-hooks.nix comparisons were not researched in a primary source.
- nix-auto-follow (the user's duplicate-inputs check) was not researched. Note that DeterminateSystems/flake-checker (below) covers a different policy (nixpkgs age, branch and owner), not duplicate inputs.

## Automated lock updates (update-flake-lock, Renovate, cadence, auto-merge, handling unstable breakage)

### Takeaway
The de facto choice is DeterminateSystems/update-flake-lock on a weekly (or twice-weekly) cron. It needs a PAT or GitHub App token so the PR triggers CI. Renovate's Nix manager is still beta and opt-in. Track `nixos-unstable` (not `nixpkgs-unstable`) for a NixOS host, because it advances only after Hydra's NixOS boot tests pass. A 2026 community PSA recommends `channels.nixos.org` tarball URLs over `github:` URLs.

### Cited Findings
- update-flake-lock opens a PR updating `flake.lock`. As of v3 it "no longer automatically installs Determinate Nix to the action runner", so you must install Nix first (examples use `DeterminateSystems/determinate-nix-action@v3`). README examples reference `@main`. — [DeterminateSystems/update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock)
- Key inputs: `inputs` (space-separated subset), `pr-title`, `pr-labels`, `pr-reviewers`, `pr-assignees`, `token`, `sign-commits` with `gpg-private-key`, `gpg-passphrase` and `gpg-fingerprint`, `nix-options`, `path-to-flake-dir`, and git author and committer fields. — [update-flake-lock README](https://github.com/DeterminateSystems/update-flake-lock)
- CI caveat, quoted: "GitHub Actions doesn't run workflows when a branch is pushed by or a PR is opened by a GitHub Action." Fixes: close and reopen the PR manually, or pass a PAT (classic `repo` scope, or fine-grained Contents and Pull Requests read/write). — [update-flake-lock README](https://github.com/DeterminateSystems/update-flake-lock)
- Example schedules: `0 0 * * 0` (weekly) and `0 0 * * 1,4` (twice weekly), plus `workflow_dispatch`. — [update-flake-lock README](https://github.com/DeterminateSystems/update-flake-lock)
- Version tags seen in the wild include v22 (2024) and `@v28` (a 2025/26 Debian-packaged workflow). — [marketplace news 2024](https://devops-actions.github.io/github-actions-marketplace-news/blog/2024/06/04/update-nix-flake-lock); [Debian sources prismlauncher update-flake.yml](https://sources.debian.org/src/prismlauncher/10.0.5-2/.github/workflows/update-flake.yml)
- Determinate pairs this with the Nix Flake Checker, which vets each update PR. — [Determinate docs: GitHub Actions](https://docs.determinate.systems/guides/github-actions/)
- flake-checker checks that nixpkgs refs are in the supported list (e.g. `nixos-25.11`, `nixos-26.05`, `nixos-unstable`), are "less than 30 days old", and are owned by "NixOS". By default it "always exits with a status code of 0" in Actions, so it warns rather than fails. CEL `--condition` policies are supported, for example `supportedRefs.contains(gitRef) && numDaysOld < 30 && owner == 'NixOS'`. — [DeterminateSystems/flake-checker](https://github.com/DeterminateSystems/flake-checker)
- Renovate's `nix` manager is "currently in beta testing, so you must opt-in" (`"nix": {"enabled": true}`). It matches `flake.nix`, updates `flake.lock` inputs via the `git-refs` datasource, and supports `lockFileMaintenance`, which it delegates to Nix as an external command. `depName` is the input name and `packageName` is the root URL. — [Renovate docs: Nix manager](https://docs.renovatebot.com/modules/manager/nix/)
- `nixos-unstable` requires additional NixOS system-level tests (the Hydra `nixos/unstable/tested` job, including tests that NixOS boots) before advancing, so it can lag `nixpkgs-unstable`. `nixpkgs-unstable` is preferred for non-NixOS uses (devshells, macOS, WSL). — [NixOS Wiki: Channel branches](https://wiki.nixos.org/wiki/Channel_branches); [Discourse: Differences between Nix channels](https://discourse.nixos.org/t/differences-between-nix-channels/13998/5)
- Sept 2026 PSA: use `https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst` instead of `github:nixos/nixpkgs/...`. Claimed benefits are about 20% smaller downloads (zstd), no GitHub rate limiting, an included command-not-found database, IPv6, and forge independence. It locks properly via the lockable HTTP tarball protocol and works with `nix flake update`. There is a related nixpkgs PR (#560768) to change the `nixos-generate-config` default. A dissenting note: zstd decompression is slow on weak CPUs. — [Discourse PSA: use nixos.org tarballs for your flake inputs](https://discourse.nixos.org/t/psa-use-nixos-org-tarballs-for-your-flake-inputs/79950)
- `nix-update`-based actions exist for bumping packages defined in a flake (not lockfile inputs). — [Discourse: GitHub action to update packages using nix-update](https://discourse.nixos.org/t/github-action-to-updates-packages-defined-in-a-flake-using-nix-update/26352)

### Inferences
- A good fit: switch the nixpkgs input to `nixos-unstable`, ideally as the channels.nixos.org tarball. Add a weekly update-flake-lock workflow using a fine-grained PAT or GitHub App token (repo-scoped, contents and PR write only). CI on that PR would run `nix flake check`, a full toplevel build and a closure diff comment. Enable GitHub auto-merge with a branch protection rule requiring CI. Because the branch is already Hydra-tested, CI mostly catches config-specific breakage such as removed options, renamed packages and home-manager incompatibility.
- Auto-merge only means "it builds", not "it works on my hardware". Merge does not deploy (no autoUpgrade), so the human still chooses when to `switch`. That keeps the rollback path intact.
- Pin-to-known-good on breakage: either revert the lock PR, or temporarily override a single input (`nix flake update nixpkgs --override-input ...` or a pinned rev in `flake.nix`). update-flake-lock's `inputs` option can update other inputs while nixpkgs is held.
- Whether a tarball input URL is compatible with Renovate's `git-refs` datasource and flake-checker's owner check is unverified. flake-checker's "owner == NixOS" check is GitHub-specific and may not apply. Test before adopting both.

### Gaps
- No primary source found for GitHub's handling of auto-merge for bot PRs, or for GitHub App vs PAT trade-offs in this action (the README mentions only PATs).
- No authoritative cadence recommendation. Weekly is the README default, and twice-weekly appears in examples.
- Renovate behaviour with channels.nixos.org tarball inputs is undocumented.

## Closure and package diffs in PRs (nvd, dix, nix-diff, nh, PR-comment actions)

### Takeaway
dix has largely replaced nvd as the version-diff tool (nh uses it). For PRs, natsukium/nix-diff-action (alpha) builds or evaluates base and head and posts a dix diff comment. `nix store diff-closures` is the built-in, experimental fallback, and nix-diff is for derivation-level "why did this rebuild" debugging.

### Cited Findings
- nh uses dix for diffs: "Compared to the previous diffing utility, nvd, dix is more than twice as fast." nh provides `nh os switch/boot/build`, `--dry`, `nh os dry-activate`, `nh os info --json`, generation rollback, and `nh clean` (a `nix-collect-garbage` reimplementation that also cleans gcroots, with time-based retention, e.g. `--keep-since 4d --keep 3`). — [nix-community/nh README](https://github.com/nix-community/nh)
- NH v4 shows a build tree and upgraded packages and asks for confirmation before switching. It adds `nh os info` and `nh os rollback`. — [Discourse: NH v4 announcement](https://discourse.nixos.org/t/nh-v4-announcement/66062.md)
- natsukium/nix-diff-action "Compare[s] Nix derivations between base and PR branches using dix" and posts PR comments. It is flakes-only, labelled alpha, and the README recommends pinning to a release or SHA. It has `full`, `diff-only` (matrix) and `comment-only` modes, takes `attributes` as a YAML list, e.g. `nixosConfigurations.<host>.config.system.build.toplevel`, and `build: true` enables closure-size comparison. Permissions are `contents: read` and `pull-requests: write`. Fork PRs need `pull_request_target`, with the stated security caveats. — [natsukium/nix-diff-action](https://github.com/natsukium/nix-diff-action)
- A fork of nix-diff-action self-describes as "vibecoded" and not for production. Use the original. — [oake/nix-diff-action mirror](https://gh.r-mj.com/oake/nix-diff-action)
- `nix store diff-closures` shows added, removed and version-changed packages between two closures. It is experimental CLI. — [Nix manual: nix3-store-diff-closures](https://nix.dev/manual/nix/2.18/command-ref/new-cli/nix3-store-diff-closures)
- nvd and nix-diff are both used to see what changed in system upgrades. nix-diff explains derivation differences. — [Discourse: troubleshoot diff channel upgrades](https://discourse.nixos.org/t/how-to-troubleshoot-diff-channel-upgrades/28360/2)

### Inferences
- For this repo, add nix-diff-action (pinned by SHA) on `pull_request` with the host toplevel attribute. With `build: false` it diffs derivations cheaply. `build: true` gives closure sizes but requires a full build, so do it in the same job as the CI build to avoid building twice. Since the repo is single-user, `pull_request_target` is unnecessary.
- Locally, `nh os switch` replaces `nixos-rebuild switch` and shows the dix diff and confirm prompt before activation. This is a good human gate for lock-update merges.

### Gaps
- dix's upstream repo and version were not fetched directly. The nix-diff-action README says dix 1.x–3.x are supported.
- Other PR-diff actions (e.g. nvd-based ones) were not found in searches.

## Testing (NixOS VM tests, build-vm, home-manager activation, boot tests in CI)

### Takeaway
`pkgs.testers.runNixOSTest` is the current API. Full VM tests of a desktop laptop config are mostly overkill. The highest-value tests are "toplevel builds" plus perhaps one cheap VM test that boots the host config (with hardware-specific modules stubbed) to multi-user.target and checks the user's home-manager unit succeeded. GitHub-hosted Linux runners can expose /dev/kvm after a udev or group tweak, which makes this practical.

### Cited Findings
- "NixOS VM tests are defined using the `testers.runNixOSTest` function", with `nodes` (named machine configs, each one a VM) and a Python `testScript` (string or function of `nodes`). The interactive driver (`driverInteractive`) supports `machine.start()`, `start_all()` and `machine.shell_interact()`. Test results are cached in the store. — [nix.dev: Integration testing with VMs](https://nix.dev/tutorials/nixos/integration-testing-using-virtual-machines.html)
- nix.dev notes that CI needs hardware acceleration for these tests, which many CI providers don't offer, and links a guide on disabling acceleration for GitHub Actions. — [nix.dev: Integration testing with VMs](https://nix.dev/tutorials/nixos/integration-testing-using-virtual-machines.html)
- The NixOS manual has sections on graphical tests, interactive mode, system requirements and hardware features (e.g. Wi-Fi) for NixOS tests. — [NixOS manual: NixOS Tests](https://nixos.org/manual/nixos/unstable/#sec-nixos-tests)
- Running QEMU with KVM on `ubuntu-latest` hosted runners works after granting the runner user access to `/dev/kvm`. Older discussions said standard runners lacked hardware virtualization, so verify the runner size. — [DEV: Ubuntu cloud image with QEMU/KVM in GitHub Actions](https://dev.to/vast-cow/running-ubuntu-minimal-cloud-image-with-qemu-kvm-and-ssh-in-github-actions-3lnk); [actions/runner-images discussion #7191](https://github.com/actions/runner-images/discussions/7191); [GitHub-hosted runners docs](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)

### Inferences
- Cost/benefit for a single laptop: building `toplevel` in CI catches most breakage (eval errors, removed options, build failures). VM tests add value for boot and activation regressions (systemd units, home-manager activation, display manager start), but desktop closures are large and hardware modules (GPU, fingerprint, TPM, disko/LUKS) must be mocked.
- A pragmatic middle ground: a single `checks.<system>.vm-boot` using `runNixOSTest` that imports the host's modules minus the hardware config and asserts `machine.wait_for_unit("multi-user.target")` and `machine.wait_for_unit("home-manager-<user>.service")`. Run it on lock-update PRs only (or nightly), not every push.
- `nixos-rebuild build-vm` (and `nh os build-vm`, if available) is a local manual smoke test, not something to automate.
- Home-manager as a NixOS module activates via a systemd unit per user, which a VM test can check. Building the toplevel already builds the HM generation, but does not run activation.

### Gaps
- Could not fetch the NixOS manual test chapter body (the page was too large). Specific KVM requirements, OCR (`enableOCR`) and `nodes.*.virtualisation` options are not quoted here.
- No primary source on the exact GitHub udev rule. The commonly used snippet (`echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666"' > /etc/udev/rules.d/99-kvm4all.rules`) is from memory and unverified here.
- No source found on community consensus about "VM tests for desktop configs".

## Supply-chain and security (Action pinning, flake input trust, accept-flake-config, substituters, vulnerability scanning, SBOM, commit signing)

### Takeaway
The main real-world risks are mutable GitHub Action tags (tj-actions, March 2025) and Nix settings that grant root (`accept-flake-config`, untrusted substituters, `trusted-users`). Pin every action by full SHA (with a version comment, kept updated by Dependabot or Renovate), never enable `accept-flake-config`, and declare substituters only in system config. Closure scanning (vulnix, sbomnix/vulnxscan) is noisy and best run as informational, not gating.

### Cited Findings
- tj-actions/changed-files compromise (CVE-2025-30066, March 10–14, 2025): attackers repointed all existing tags to a malicious commit that dumped secrets to logs. The likely entry was a compromise of reviewdog/action-setup@v1 (CVE-2025-30154). CISA added both to KEV. — [CISA alert](https://www.cisa.gov/news-events/alerts/2025/03/18/supply-chain-compromise-third-party-github-action-cve-2025-30066); [Unit 42](https://unit42.paloaltonetworks.com/github-actions-supply-chain-attack/); [Semgrep](https://semgrep.dev/blog/2025/popular-GitHub-action-tj-actionschanged-files-is-compromised)
- Guidance from incident write-ups is to pin actions to full commit SHAs rather than tags. Caveats: pinning only helps if the pinned SHA predates the compromise, and Dependabot alerts reportedly don't cover SHA-pinned actions. Tools like pinact automate SHA pinning. — [Semgrep](https://semgrep.dev/blog/2025/popular-GitHub-action-tj-actionschanged-files-is-compromised); [DEV: The pin you stopped reading](https://dev.to/crimsondhaks/the-pin-you-stopped-reading-16i); [Classmethod: pinact](https://dev.classmethod.jp/en/articles/hardening-github-actions-with-pinact-commit-sha-semver/)
- nix-diff-action itself recommends pinning to a release or commit SHA because it is alpha. The update-flake-lock and flake-checker READMEs show `@main`, which you should not copy as-is. — [nix-diff-action](https://github.com/natsukium/nix-diff-action); [update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock); [flake-checker](https://github.com/DeterminateSystems/flake-checker)
- NixOS/nix #9649 (open, opened Dec 2023): with `accept-flake-config`, "any flake build (`nix build`, `nix develop`, `nix run`, etc.) gets root access". Settings like `post-build-hook` and `substituters` can execute code as root. A Nix team member confirmed "there are a bunch of other settings that allow you to run arbitrary code as root, including `substituters`". Lix changed the setting to warn loudly. No fix in Nix itself per the issue page. — [NixOS/nix#9649](https://github.com/NixOS/nix/issues/9649)
- `accept-flake-config` defaults to false. Without it, only a small allowlist of `nixConfig` options applies without confirmation. Others (substituters, etc.) prompt. — [Nix manual: nix.conf (2.32)](https://nix.dev/manual/nix/2.32/command-ref/conf-file)
- Community view: accepting a flake's `nixConfig` substituter prompt effectively trusts that cache. Configure caches in system Nix config instead. — [Discourse: Interactive flake settings: nixConfig](https://discourse.nixos.org/t/interactive-flake-settings-nixconfig/76721); [Discourse: UX problems with flakes and custom caches](https://discourse.nixos.org/t/ux-problems-with-flakes-and-custom-caches-substituters/23691)
- flake-checker's owner check (nixpkgs must come from GitHub owner "NixOS") guards against forked or non-upstream nixpkgs inputs. — [flake-checker](https://github.com/DeterminateSystems/flake-checker)
- vulnix scans a Nix store path and its transitive closure against NVD. — [vulnix on PyPI](https://pypi.org/project/vulnix)
- sbomnix (tiiuae) generates CycloneDX/SPDX SBOMs for Nix targets. Its `vulnxscan` aggregates Grype, OSV and vulnix, and defaults to runtime deps (`--buildtime` for build deps). — [tiiuae/sbomnix](https://redirect.github.com/tiiuae/sbomnix); [DeepWiki: sbomnix](https://deepwiki.com/tiiuae/sbomnix)
- A user reports vulnxscan missed Python deps, while Grype on the sbomnix SBOM found matches (e.g. openssl). Results vary by scanner. — [Discourse: vulnerability scanning with Nix SBOMs](https://discourse.nixos.org/t/how-to-do-vulnerability-scanning-with-nix-sboms/66161)
- update-flake-lock supports GPG-signed commits (`sign-commits`). — [update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock)

### Inferences
- Checklist for this repo:
  - Pin all `uses:` by SHA with `# vX.Y` comments, and let Dependabot (`package-ecosystem: github-actions`) or Renovate bump them.
  - Set top-level `permissions: contents: read` and grant write only to the update and diff jobs.
  - Keep `accept-flake-config` off, both locally and in CI install-nix `extra-conf`.
  - Declare `nix.settings.substituters` and `trusted-public-keys` in the NixOS config. Avoid `nixConfig` in the flake, and do not add the user to `trusted-users`.
  - Add flake-checker in warn mode.
  - Run vulnix or vulnxscan weekly as a job summary artifact, not a gate (NVD/CPE matching on unstable produces many false positives).
- The existing grep leak-check could be complemented by gitleaks or GitHub secret scanning with push protection (free for public repos). This is unverified here, so treat it as a suggestion.
- Commit signing: GitHub supports SSH-key signing and branch rules requiring signed commits. Combine this with a GitHub App token for bot commits (bot commits made via the API are signed by GitHub). Not verified in fetched sources.

### Gaps
- bombon (CycloneDX SBOM for Nix) was not researched in fetched sources.
- No source found on GitHub's 2025–2026 org-level "require SHA pinning" policy setting. The search found none.
- The NixOS Security Team's vulnerability tracking tools for nixpkgs (if any are user-consumable) were not covered.

## Deployment and rollback hygiene for a laptop (autoUpgrade vs manual, generation limits, known-good generation, nixos-anywhere/disko)

### Takeaway
For an unstable laptop, manual `nh os switch` (or `boot`) after a CI-green lock PR beats `system.autoUpgrade`. If autoUpgrade is used, point it at the repo's merged `flake.lock` (no local input updates) with `operation = "boot"` and no reboot. Pair it with nh's clean and keep-N retention so `/boot` doesn't fill. disko plus nixos-anywhere make the reinstall itself declarative and reproducible.

### Cited Findings
- `system.autoUpgrade` with flakes: `flake = "/path/to/flake"`, `dates`, `randomizedDelaySec`, and `flags` such as `--commit-lock-file`. The `--update-input` flag is deprecated in nixos-rebuild. `allowReboot` defaults off in examples. Warning: "Do not use flake-specific flags with channel-based systems, as they will cause the upgrade to fail silently." Automatic GC matters to avoid full `/boot` and `/`. — [NixOS Wiki: Automatic system upgrades](https://wiki.nixos.org/wiki/Automatic_system_upgrades)
- home-manager has `services.home-manager.autoUpgrade` (`useFlake`, `flakeDir`, `frequency`, `preSwitchCommands = [ "nix flake update" ]`, Persistent timer). — [NixOS Wiki: Automatic system upgrades](https://wiki.nixos.org/wiki/Automatic_system_upgrades)
- nh `clean` provides time and count retention (`--keep-since 4d --keep 3`) via a NixOS module option (`clean.extraArgs`). `nh os info` distinguishes running vs boot-default generations, and nh supports generation rollback. — [nix-community/nh](https://github.com/nix-community/nh); [NH v4 announcement](https://discourse.nixos.org/t/nh-v4-announcement/66062.md)
- nixos-anywhere installs NixOS over SSH (kexec into an installer if needed, at least 1 GB RAM, x86-64 Linux, no Wi-Fi). It "makes use of the disko tool to handle the partitioning and formatting of the disks", and "You can use the stored configuration to repeat the same installation". — [nix-community/nixos-anywhere](https://github.com/nix-community/nixos-anywhere)

### Inferences
- Recommended flow: lock-update PR, then CI (flake check, build, dix diff, optional VM boot test), then auto-merge. Locally, `git pull && nh os switch` (review the diff) on a day you can tolerate breakage. If it breaks, pick the previous generation in the bootloader or run `nh os rollback`.
- Set `boot.loader.systemd-boot.configurationLimit` (e.g. 10–20) so `/boot` (often a small ESP) doesn't fill. Pin a known-good generation by keeping a gcroot or a git tag of the last known-good lock. The bootloader's own list is not durable once GC runs.
- autoUpgrade on a laptop has drawbacks: it runs on battery or metered networks, and on unstable it can activate untested changes. If used, set `operation = "boot"` with `allowReboot = false` (the change applies at the next user-initiated reboot) and point `flake` at `github:owner/repo` so it only consumes CI-merged locks.
- Adding a disko config to the repo (and testing it with `nix build .#nixosConfigurations.<host>.config.system.build.diskoScript` or a VM) makes laptop reinstall a one-command operation. Wi-Fi-only laptops can't use nixos-anywhere directly over Wi-Fi without a custom installer, so a USB installer with `disko-install` or wired Ethernet is likely needed.

### Gaps
- Did not fetch the NixOS option docs for `system.autoUpgrade.operation`, `boot.loader.systemd-boot.configurationLimit` or `boot.loader.grub.configurationLimit`. The option names are from general knowledge and should be verified against search.nixos.org/options.
- disko's own README (including `disko-install` and its VM test support) and nixos-anywhere's `--vm-test` flag were not verified.
- No source found that quantifies laptop autoUpgrade failure rates on nixos-unstable.
