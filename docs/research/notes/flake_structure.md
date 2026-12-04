# Structuring a personal NixOS + home-manager flake configuration (2025–2026)

Research date: 2026-12-04. Sources are mostly 2025–2026 Discourse threads, project READMEs, nix.dev and vendor docs. Older guidance is labelled with its date. Inferences are kept separate from cited facts.

## 1. Repo/flake layout: flake-parts vs plain flakes vs frameworks (snowfall, blueprint, dendritic); NixOS vs home-manager vs raw dotfiles; standalone HM vs HM-as-module

### Takeaway
No single layout is the community standard. For one host, plain flakes with a simple `hosts/ modules/ home/` split are widely called "simple enough". The dendritic pattern (every file is a flake-parts module, one feature per file, spanning NixOS/HM/darwin) is the most-discussed 2025–2026 trend, but it is criticized as complex and as "overkill" for one or two hosts. Raw dotfiles linked with mkOutOfStoreSymlink are a legitimate choice for configs you edit often, such as Neovim, but you lose rollback and atomicity for those files.

### Cited Findings
**Plain flakes and small setups**
- In the June 2025 thread "How do you structure your NixOS configs?", several users run plain flakes with `core/`, `home/`, `hosts/` directories (plus `overlays/` and packages folders) and pass `specialArgs` to each host. hugosenari said a framework is "Overkill for sure" with one host and still overkill with two. kaleocheng: "simple enough but works." fzakaria: "sometimes having it all in a single file is best." — [Discourse: How do you structure your NixOS configs? (Jun 2025)](https://discourse.nixos.org/t/how-do-you-structure-your-nixos-configs/65851)
- Misterio77's nix-starter-configs offers two templates. "Minimal" has `nixos/configuration.nix` and `home-manager/home.nix`. "Standard" adds `pkgs/` for custom packages (buildable via `nix build .#name`), `overlays/default.nix`, and custom NixOS and HM module dirs. The README warns the repo may become outdated because the ecosystem moves fast. — [Misterio77/nix-starter-configs](https://github.com/Misterio77/nix-starter-configs)

**Dendritic pattern**
- Definition: every non-entry Nix file is a module of one top-level config (usually flake-parts). Each file implements one feature across every config class it applies to, and its path names that feature. Lower-level configs (NixOS, HM, darwin) are stored as `deferredModule` option values and can merge under one name. — [mightyiam/dendritic](https://github.com/mightyiam/dendritic)
- Claimed benefits: every file has a known type; files can be auto-imported (e.g. [vic/import-tree](https://github.com/vic/import-tree)); paths carry no meaning, so files can be freely moved or split; it removes the `specialArgs`/`extraSpecialArgs` pass-through because every file can read and write the top-level `config`. — [mightyiam/dendritic](https://github.com/mightyiam/dendritic)
- Guidance from the repo: declare your own options rather than relying only on `flake.modules`; avoid creating a separate named module for every lower-level module; avoid `enable` options where possible, so importing a module enables its feature; files built with `callPackage` can sit alongside if excluded from auto-import. Example repos it lists (unvouched): mightyiam/infra, vic/vix, drupol/nixos-x260, GaetanLepage/nix-config. — [mightyiam/dendritic](https://github.com/mightyiam/dendritic)
- Criticism: some find that squashing everything into flake-parts modules hides each file's purpose, and others ask whether it is new at all, since it is just flake-parts as an application of `evalModules`. The author has since decoupled the pattern from flakes and flake-parts, and a Dec 2025 "dendritic-unflake" example exists. Related projects: Dendrix and Dennix (distributions) and nix-grove (an alternative). — [Discourse: The dendritic pattern](https://discourse.nixos.org/t/the-dendritic-pattern/61271); [Dendritic-unflake (Dec 2025)](https://discourse.nixos.org/t/dendritic-unflake-example-dendritic-setup-without-flakes-nor-flake-parts/73069); [Dendrix](https://discourse.nixos.org/t/dendrix-dendritic-nix-configurations-distribution/65853); [nix-grove](https://discourse.nixos.org/t/nix-grove-configuration-framework-for-flake-parts/79444)
- In the 2025 structure thread, drupol and vic favor dendritic (vic: "Dendritic is only about cross-cutting concerns across different nix config classes"). AlexAntonik said it "feels too complex for me", and claes said "I feel lost" until vic explained. Other frameworks mentioned: numtide **blueprint** (a standard folder structure, recommended by delliott and fzakaria) and **Unify** (being evaluated by drupol and vic). Snowfall was not mentioned. — [Discourse (Jun 2025)](https://discourse.nixos.org/t/how-do-you-structure-your-nixos-configs/65851)

**Snowfall-lib (older guidance)**
- Snowfall Lib describes itself as an opinionated layer on flake-utils-plus that auto-discovers and exports packages, overlays, modules, shells, systems and libs. The v2 announcement (pre-2025) added HM and darwin support. A Discourse reply warns against adopting such frameworks early, citing switching cost and reliance on third-party maintenance. — [snowfallorg/lib](https://github.com/snowfallorg/lib); [Snowfall Lib v2 (Discourse, older)](https://discourse.nixos.org/t/snowfall-lib-v2/33015); [Discourse: modularize configuration snippets](https://discourse.nixos.org/t/how-do-i-modularize-configuration-snippets-to-modules/37512/3)

**Home-manager modules vs raw dotfiles (mkOutOfStoreSymlink)**
- May 2026 thread "why not use mkOutOfStoreSymlink for everything?":
  - For out-of-store links: edits take effect instantly with no HM switch; leoperegrino keeps Neovim out-of-store because it changes often; samestep likes that edits show up as uncommitted git changes.
  - Against: tejing says rollbacks and atomic changes stop working, remote deploys and fresh installs get harder, and HM's value is generating configs from options. QuBe notes that cross-module integrations (e.g. Stylix theming Kitty) need the config in Nix.
  - Design history: per rycee, HM deliberately avoided string `source` values to discourage out-of-store links.
  - TLATER notes HM module quality is uneven.
  — [Discourse: why not use mkOutOfStoreSymlink for everything? (May 2026)](https://discourse.nixos.org/t/managing-config-files-why-not-use-mkoutofstoresymlink-for-everything/77643)
- Common pattern: `home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/path/to/repo/nvim";`. With flakes, relative paths get copied into the store and break the "live" link, so use an absolute path or one built from `config.home.homeDirectory`. Reported caveat: it does not work with `recursive = true`. — [Discourse: How to manage dotfiles with HM](https://discourse.nixos.org/t/how-to-manage-dotfiles-with-home-manager/30576/2); [Discourse: HM mkOutOfStoreSymlink and nixUnstable](https://discourse.nixos.org/t/home-manager-mkoutofstoresymlink-and-nixunstable/37241); [gist: auto-symlink ~/.config](https://gist.github.com/mawkler/195def384fd3f73aeb9a965c82781483)

**Standalone HM vs NixOS module**
- Standalone mode uses `homeConfigurations` and `home-manager switch --flake .#user@host`. In module mode, the user's config sits under `home-manager.users` and rebuilds with `nixos-rebuild`. The module approach is required for impermanence setups. — [Misterio77/nix-starter-configs](https://github.com/Misterio77/nix-starter-configs)
- HM remains essential on non-NixOS hosts (TLATER). — [Discourse (May 2026)](https://discourse.nixos.org/t/managing-config-files-why-not-use-mkoutofstoresymlink-for-everything/77643)

### Inferences
- For a single Framework laptop, the current setup (plain flake, HM as a NixOS module, a few custom modules) matches what the community considers appropriate. Migrating to dendritic/flake-parts pays off mainly with multiple hosts or classes (NixOS + darwin + standalone HM). A cheap middle step is adopting flake-parts only for `perSystem` (formatter, devShell, checks) without restructuring modules.
- A reasonable split:
  - NixOS modules for system services, hardware, boot and Hyprland session enablement.
  - HM modules where options generate config or integrate across programs (theming, shell integration).
  - mkOutOfStoreSymlink only for fast-iterating configs (Neovim/LazyVim, Hyprland keybinds while tuning), accepting the loss of rollback for those files.
- HM-as-module (current choice) gives atomic system+home rollbacks. Standalone HM would only help if home changes need to deploy without root or to non-NixOS machines.

### Gaps
- I did not verify current maintenance activity for snowfall-lib or blueprint (commit history not fetched).
- I did not fetch and review specific configs from Mic92, fufexan or ryan4yin, so I make no claims about their exact current layouts.

## 2. Input hygiene: follows, duplicate nixpkgs, pinning (unstable vs stable+unstable), update cadence and automation, rollback

### Takeaway
`follows` is a trade-off, not a free win. It cuts duplicate nixpkgs evaluation and downloads, but runs input flakes against a nixpkgs their authors never tested, and their prebuilt binary-cache outputs no longer match. The 2026 community stance (TLATER) is to use `follows` by default and drop it where builds break or where the input ships its own cache, as llm-agents.nix does. Automate lock updates (weekly PR via update-flake-lock or a manual `nix flake update` cadence) and rely on NixOS generations for rollback.

### Cited Findings
- "How safe is follows?" (fzakaria, Aug 31, 2026): data from indexing 12,000+ flakes suggests a `follows` line typically makes a flake use a nixpkgs ~1.5 years newer than its author tested, sometimes ~5 years. TLATER replied that skipping `follows` is also unsafe, since you miss security updates. He recommends using `follows` and removing it only when a build breaks, using fewer flakes and preferring nixpkgs-native packages, and mentions the `flake-edit` tool for adding follows recursively. — [Discourse: How safe is follows? (Sep 2026)](https://discourse.nixos.org/t/how-safe-is-follows/79866); [fzakaria blog](https://fzakaria.com/2026/08/31/how-safe-is-follows)
- A Discourse thread quotes the Nix manual saying it is generally not useful to eliminate transitive nixpkgs inputs this way. A separate point: inputs built against a different nixpkgs get different store paths and may miss binary caches. — [Discourse: Is inputs.*.inputs.nixpkgs.follows useful?](https://discourse.nixos.org/t/is-inputs-inputs-nixpkgs-follows-nixpkgs-any-useful/70810); [Discourse: The Nix sandbox is a hidden input](https://discourse.nixos.org/t/the-nix-sandbox-is-a-hidden-input/79269)
- llm-agents.nix README: if you set `llm-agents.inputs.nixpkgs.follows = "nixpkgs"`, your nixpkgs "must also track `nixpkgs-unstable` and be reasonably current", and a stable branch "**will** break eventually". This supports the user's deliberate choice not to follow it. — [numtide/llm-agents.nix](https://github.com/numtide/llm-agents.nix)
- zimbatm's "1000 instances of nixpkgs" (Jan 2022, older but still canonical):
  - Each nixpkgs instance costs ~100 MiB RAM and ~1 s of evaluation.
  - Prefer `inputs.nixpkgs.legacyPackages.<system>` over `import nixpkgs {}`.
  - Use `follows`.
  - Consume a dependency's `packages` output rather than its overlay.
  — [zimbatm.com](https://zimbatm.com/notes/1000-instances-of-nixpkgs)
- ryan4yin's book (stable + unstable together):
  - Add a second input (e.g. `nixpkgs-stable`), instantiate it once in `flake.nix` with `system` and `config.allowUnfree`, and pass it via `specialArgs` (e.g. `pkgs-stable.vscode`).
  - Bare `import nixpkgs` does not inherit `nixpkgs.hostPlatform`.
  - Each instance adds eval time and memory, so create all instances in `flake.nix`, not in submodules.
  - Overlaying a pinned library (e.g. `mesa`) forces dependents to recompile.
  — [NixOS & Flakes Book: downgrade/upgrade packages](https://nixos-and-flakes.thiscute.world/nixos-with-flakes/downgrade-or-upgrade-packages)
- PSA (Sep 2026): use `https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst` as the nixpkgs input instead of `github:`. Reasons: ~20% smaller downloads, no GitHub rate limits, forge independence, a bundled command-not-found DB, and IPv6. It is a lockable tarball, so `nix flake update` works. Caveats from replies: zstd decompression is slow on weak CPUs, and you should not use registry shorthand (`nixpkgs/...`) in `inputs`. Note that `nixos-unstable` (Hydra-tested for NixOS) differs from `nixpkgs-unstable`, which the author suggests for non-NixOS project flakes. — [Discourse PSA (Sep 2026)](https://discourse.nixos.org/t/psa-use-nixos-org-tarballs-for-your-flake-inputs/79950)
- A reply argues for pinning a specific nixpkgs ref (vs. a moving branch) to avoid "temporal cache misses from hydra". — [Discourse: Questions about inputs.nixpkgs](https://discourse.nixos.org/t/questions-about-inputs-nixpkgs/69095/25)
- Channels in mid-2026: the realistic NixOS options are stable `nixos-26.05` or `nixos-unstable`. — [Discourse (Jun 2026)](https://discourse.nixos.org/t/old-nixos-new-nixos-lixos-or-determinate-systems-nixos/78109)
- Automation: DeterminateSystems/update-flake-lock opens a PR with the refreshed `flake.lock` on a cron (e.g. weekly `0 0 * * 0`). It can target specific `inputs`, and v3 no longer installs Nix itself. Caveats: PRs opened by an Action do not trigger CI unless you supply a PAT, and a targeted `inputs` update may also refresh other stale inputs. — [DeterminateSystems/update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock)
- Determinate Nix 3.8 changelog mentions "improved flake locks". — [Discourse: Determinate Nix 3.8.0 changelog](https://discourse.nixos.org/t/determinate-nix-3-8-0-changelog-a-faster-nix-flake-check-improved-flake-locks-and-lazy-trees-rolled-out-to-20-of-users/66499)

### Inferences
- For this config:
  - Make `nixos-hardware` (no nixpkgs dependency of note), `disko`, `home-manager`, `nix-index-database`, NUR and `lazyvim-nix` follow nixpkgs.
  - Keep llm-agents.nix and possibly nix-vscode-extensions un-followed, and add their substituters, so their binary caches hit.
  - `flake-utils` can usually be removed or made to follow a single `systems` input. It is mostly needed only for multi-system outputs, which a one-host laptop config does not need.
  - Use `nix flake metadata` / `nix flake info` to spot duplicate nixpkgs in the lock.
- Pinning strategy: staying on `nixos-unstable` (not `nixpkgs-unstable`) for a NixOS laptop gets Hydra-tested channel bumps. Add a `nixpkgs-stable` input only if specific packages regress, instantiated once and passed via `specialArgs` or an overlay attr (`pkgs.stable`).
- Rollback: NixOS generations/boot entries plus a committed `flake.lock` let you `git revert` the lock bump and rebuild. `nh os switch` shows a diff before activation.

### Gaps
- No primary source fetched for `nh` features (diff and confirm, `nh os switch --ask`) or for nvd/nix-diff; those are general knowledge, not cited.
- No authoritative survey data on how often people update locks (weekly vs monthly).

## 3. Secrets management for a public config

### Takeaway
sops-nix and agenix/ragenix both keep secrets encrypted in git and decrypt at activation to `/run/...`. That makes committing encrypted secrets to a public repo acceptable. sops-nix is more featureful (multiple key types, templating, an HM module). agenix is simpler and SSH-key based. The user's runtime-sourced untracked local files are a valid, lower-tooling option for non-system values, but they are not reproducible.

### Cited Findings
- NixOS wiki comparison:
  - **sops-nix**: age, PGP or SSH keys (YubiKey via gnupg); decrypts to `/run/secrets` with configurable permissions; templating supported; encrypted in the store.
  - **agenix**: age with user/host SSH keys (no ssh-agent support); decrypts at activation with the host key to `/run/secrets` (or a configured path); no templating.
  - **ragenix**: a Rust drop-in for agenix.
  - Others: agenix-rekey, vaultix (templating), secrix, systemd Credentials (encrypted in the store, decrypted per service).
  - Encrypted-file schemes let you "store encrypted secrets in Git and still publish the repository."
  - `builtins.readFile` of secrets provides no security.
  — [NixOS Wiki: Comparison of secret managing schemes](https://wiki.nixos.org/wiki/Comparison_of_secret_managing_schemes)
- Opinions: agenix is "basically sops-nix but without the complexity of sops, and no gpg support". One poster argues agenix's encryption is weaker (unauthenticated), so the choice depends on a threat model. — [Discourse: Comparison of key/secret managing schemes](https://discourse.nixos.org/t/comparison-of-different-key-secret-managing-schemes/12001/22)
- The ekala nix-book says agenix suits people who want simplicity with SSH keys, and both tools are mature. — [ekala nix-book: secrets](https://ekala-project.github.io/nix-book/ch10-08-secrets-management.html)
- The sops-nix HM module resolves secret file paths relative to the flake, so the sops config and keys sit alongside the modules. — [Discourse: single secrets solution for NixOS and HM](https://discourse.nixos.org/t/single-secrets-solution-for-nixos-and-home-manager/28783)
- Neither tool can provide secrets needed before activation or boot. — [Discourse: Getting NixOS to keep a secret](https://discourse.nixos.org/t/getting-nixos-to-keep-a-secret/24551)

### Inferences
- For a public single-user laptop repo:
  - Anything a NixOS service needs (Wi-Fi PSKs, VPN keys, API tokens for systemd units) fits sops-nix with an age key derived from the host SSH key.
  - Work-specific non-secret identifiers (internal hostnames, org names) are better kept out of the public repo entirely. Options are the current untracked-file approach or a **private flake input** (a private git repo added as an input, e.g. `work-config`). A private input keeps them declarative while staying unpublished.
  - Encrypting metadata still publishes file and key names, which may itself leak employer context.
- Never interpolate secrets into Nix strings: `readFile` and string interpolation copy plaintext into the world-readable store.

### Gaps
- I found no 2025–2026 primary source quantifying sops-nix vs agenix adoption.
- The private-flake-input pattern for work data is common practice, but I fetched no specific source for it.

## 4. Overlays, overrides and custom packages

### Takeaway
Use overlays sparingly. Every overlay that changes a widely depended-on package causes mass rebuilds and cache misses. Adding new attributes (custom packages, `pkgs.stable`/`pkgs.unstable` aliases) is cheap. Prefer consuming an input's `packages.${system}` directly over applying its overlay, and avoid extra `import nixpkgs` instances.

### Cited Findings
- Overlays require instantiating nixpkgs, can cause hard-to-debug infinite recursion, share one global namespace, and are opaque to `nix flake show`. They still make sense when nothing consumes your repo as a dependency, or when you must patch existing attributes. — [zimbatm (2022)](https://zimbatm.com/notes/1000-instances-of-nixpkgs)
- Overriding a library like `mesa` via overlay recompiles everything depending on it. — [NixOS & Flakes Book](https://nixos-and-flakes.thiscute.world/nixos-with-flakes/downgrade-or-upgrade-packages)
- Starter-config layout: custom derivations in `pkgs/` (exposed as flake `packages`) and overlays in `overlays/default.nix`, with patches stored alongside. — [Misterio77/nix-starter-configs](https://github.com/Misterio77/nix-starter-configs)
- Determinate Nix best-practices docs exist and recommend leaving lazy trees on (relevant to eval cost). — [Determinate best practices](https://docs.determinate.systems/determinate-nix/best-practices/)

### Inferences
- Prefer `environment.systemPackages = [ inputs.foo.packages.${pkgs.system}.bar ]`, or a small overlay that only adds attrs (`final: prev: { stable = import inputs.nixpkgs-stable {...}; }`), over overlays that modify core packages.
- Use `override` and `overrideAttrs` on leaf applications, not on libraries.
- With HM as a NixOS module, `home-manager.useGlobalPkgs = true` avoids a second nixpkgs instance in HM. This is general HM knowledge, not fetched here.

### Gaps
- No 2025–2026 primary source found on measuring overlay-induced cache misses. The "How to debug nix cache misses" thread exists but was not read: https://discourse.nixos.org/t/how-to-debug-nix-cache-misses/49151

## 5. Notable public configs and guides, and what they share

### Takeaway
Common ground across starter configs, the ryan4yin book and dendritic exemplars:
- one flake as the single entry point
- hosts separated from reusable modules
- custom packages exposed as flake outputs
- nixpkgs instantiated in one place
- HM integrated per user

The dendritic community (mightyiam, vic, drupol, GaetanLepage) is the most active source of new structural ideas in 2025–2026.

### Cited Findings
- Misterio77/nix-starter-configs: a minimal/standard template pair and a widely used starting point. — [GitHub](https://github.com/Misterio77/nix-starter-configs)
- ryan4yin's "NixOS & Flakes Book": a practical guide covering multiple nixpkgs instances, specialArgs and overlays. — [nixos-and-flakes.thiscute.world](https://nixos-and-flakes.thiscute.world/nixos-with-flakes/downgrade-or-upgrade-packages)
- Dendritic exemplars listed by the pattern author: mightyiam/infra, vic/vix, drupol/nixos-x260, GaetanLepage/nix-config. — [mightyiam/dendritic](https://github.com/mightyiam/dendritic)
- nix.dev's flakes concept page explains the controversy and that flake functionality "can generally be achieved without them". — [nix.dev: Flakes](https://nix.dev/concepts/flakes)

### Inferences
- The user's setup already follows the shared patterns. The biggest gaps are likely input hygiene (follows audit, flake-utils removal), secrets tooling and lock-update automation, not layout.

### Gaps
- Mic92/dotfiles and fufexan/dotfiles were not fetched in this session, so their specific patterns are not characterized here. Both are commonly cited, and Mic92 maintains sops-nix and srvos (general knowledge, unverified here).
- The official wiki (wiki.nixos.org) Flakes page was not fetched.

## 6. Flakes status in 2026; Determinate Nix vs upstream Nix vs Lix

### Takeaway
As of late 2026, flakes are still officially experimental in upstream Nix, despite ~79% usage and a Steering Committee stabilization push. Nix team members (roberth, xokdvium) resist it. Determinate Nix declared flakes stable in its distribution in March 2025 and ships lazy trees on by default. Lix has frozen its flake feature set. For a personal laptop, all three work with flake configs. Choose based on trust and governance (Determinate's daemon is closed-source) and on recovery tooling (official ISOs ship CppNix).

### Cited Findings
**Upstream status and survey data**
- nix.dev calls flakes "an experimental extension format with outstanding issues" that "can still change". It notes the implementation "was merged without the RFC having been accepted", that Determinate "unilaterally declar[ed] the feature stable", and that Lix "consolidated the featureset" into a de facto v1. — [nix.dev: Flakes](https://nix.dev/concepts/flakes)
- 2025 NixOS Community Survey (discussed July 2026):
  - Flakes were the most-used experimental feature at 78.9%; the new CLI was at 66.7%.
  - Flakes topped the "want improved" list at 50.3%.
  - CppNix is used by 87.5% of respondents.
  — [Discourse: Discussion of flakes from 2025 survey (Jul 2026)](https://discourse.nixos.org/t/discussion-of-flakes-from-2025-nixos-community-survey-report/78853)
- In the same thread:
  - cafkafk links a Steering Committee vote, "0003-stabilize-flakes".
  - roberth and xokdvium (Nix team) oppose stabilizing now. xokdvium called it "a very poor technical decision at this time".
  - Open blockers cited: working-tree copying to the store (nix#4097) and no inputs-as-CLI-flags (nix#5663).
  - Lix's experimental flake features are in a feature freeze.
  - No formal upstream stabilization plan is described.
  — [Discourse (Jul 2026)](https://discourse.nixos.org/t/discussion-of-flakes-from-2025-nixos-community-survey-report/78853)
- Nix 2.33.0 (Dec 2025) upstreamed `nix flake clone` support for all input types from Determinate Nix 3.12.0. — [Nix 2.33 release notes](https://nix.dev/manual/nix/2.33/release-notes/rl-2.33)

**Determinate Nix**
- Determinate Nix 3.0 (Mar 5, 2025) offers a "formal stability guarantee for flakes". It calls itself a downstream distribution, not a fork, and 3.0.0 was based on Nix 2.26.3. On NixOS you install it via the `determinate` flake input from FlakeHub. — [Determinate Systems blog: Determinate Nix 3.0](https://determinate.systems/blog/determinate-nix-30/)
- Lazy trees rollout:
  - Introduced opt-in in 3.5.x (May 2025).
  - Rolled out progressively: ~5% of users at 3.7.0, then 20% by July 2025.
  - Now "stable and enabled by default" in Determinate Nix. Opt out with `lazy-trees = false` in `nix.custom.conf`, which is discouraged.
  - Lazy trees avoid copying the whole flake source into the store on each eval, the nix#4097 issue above.
  — [Determinate docs: lazy trees](https://docs.determinate.systems/determinate-nix/lazy-trees/); [Determinate best practices](https://docs.determinate.systems/determinate-nix/best-practices/); [Determinate Nix 3.5 intro (Discourse)](https://discourse.nixos.org/t/determinate-nix-3-5-introducing-lazy-trees/64350); [3.8.0 changelog](https://discourse.nixos.org/t/determinate-nix-3-8-0-changelog-a-faster-nix-flake-check-improved-flake-locks-and-lazy-trees-rolled-out-to-20-of-users/66499)
- Determinate Nix 3.15.2 was released Jan 20, 2026. A search snippet mentioned 3.23.3 adding "baked flakes", but I did not verify it. — [Determinate release notes 3.15.2](https://manual.determinate.systems/release-notes-determinate/v3.15.2); [Determinate blog](https://determinate.systems/blog)

**Choosing between them (June 2026 thread)**
- waffle8946 uses Lix for better error messages and some performance gains, and criticizes Determinate's daemon (`determinate-nixd`) as "an entirely closed-source rewrite with no plans to open-source it".
- dtomvan warns that official nixos.org installer ISOs can't serve as recovery environments for Lix systems, because the CppNix and Lix daemons are incompatible. Workarounds: a custom ISO or `nix-build --store /mnt`.
- bitbloxhub notes Determinate's nix-src can run without `determinate-nixd`, but that is unsupported.
— [Discourse: Old nixos, new nixos, lixos, or determinate? (Jun 2026)](https://discourse.nixos.org/t/old-nixos-new-nixos-lixos-or-determinate-systems-nixos/78109)

### Inferences
- Practical impact on the user's config is small. Flake configs run unchanged on all three implementations. The main day-to-day difference is eval speed for large repos: lazy trees on Determinate avoid copying the repo into the store, which matters if the repo holds large raw dotfiles or assets.
- Pure eval is unaffected; flakes already enforce it.
- Staying on upstream Nix (the default on NixOS) is the lowest-risk choice for recovery and community support.
- Because the repo is public and flakes copy the git-tracked tree into the world-readable store, untracked local files are never copied in (good for secrets). It also means anything accidentally `git add`ed lands in the store.

### Gaps
- I did not fetch Lix's own 2025–2026 blog or release notes, so Lix's flake stance relies on nix.dev and Discourse rather than a Lix primary source.
- I did not verify whether upstream Nix has merged its own lazy-trees implementation as of Dec 2026.
- The Steering Committee vote outcome on "0003-stabilize-flakes" was not confirmed.
