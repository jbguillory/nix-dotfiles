# NixOS Build, Evaluation and Rebuild Performance (2025–2026)

Context: single-user Framework laptop flake on nixpkgs-unstable with a home-manager module and several third-party flake inputs. CI is currently GitHub Actions doing eval plus `nix build --dry-run` only (no build, no cache). Notes are current to early December 2026. Upstream Nix manual is at 2.36.0 (https://nix.dev/manual/nix/latest/command-ref/conf-file.html). Latest Determinate Nix seen is 3.23.3, Oct 2026. Latest Lix seen is 2.95, Mar 2026.

## Binary caches: hit rates, why custom configs miss, and cache options (Cachix / Attic / FlakeHub / Magic Nix Cache / cache-nix-action / S3)

### Takeaway
cache.nixos.org only covers what Hydra builds from an unmodified nixpkgs revision. Unfree packages, anything overridden or overlaid, and anything from a nixpkgs revision Hydra didn't build will miss and compile locally. For a personal laptop, the cheapest effective fix is a CI job that builds the toplevel and pushes to a personal cache. Options are Cachix (hosted), Attic (self-hosted), FlakeHub Cache (paid), or the GitHub-Actions-cache-backed Magic Nix Cache / cache-nix-action, which only help CI itself. Magic Nix Cache's free tier was shut down in Feb 2025 and revived in June 2025 on a reverse-engineered API.

### Cited Findings
- **Unfree is never on cache.nixos.org.** Official Hydra does not build unfree packages. Most `cudaPackages` and anything built with `cudaSupport = true` (PyTorch, MAGMA) are not published there. Community caches cover CUDA: `cache.nixos-cuda.org` (per the NixOS wiki) and `cache.flox.dev`. — [Petition thread](https://discourse.nixos.org/t/petition-to-build-and-cache-unfree-packages-on-cache-nixos-org/17440); [NixOS wiki CUDA](https://wiki.nixos.org/wiki/CUDA); [Flox CUDA cache docs](https://flox.dev/docs/concepts/cuda-catalog-and-cache)
- **Unfree is a config setting, not a cache setting.** `nixpkgs.config.allowUnfree = true;` (or `allowUnfreePredicate`) makes the package evaluate. It does not make a binary available. — [NixOS wiki Unfree software](https://wiki.nixos.org/wiki/Unfree_Software); [nvidia-x11 thread](https://discourse.nixos.org/t/error-package-nvidia-x11/64325)
- **Flake inputs that instantiate their own nixpkgs** cause extra evaluation, and can produce derivations for a different nixpkgs revision than yours. That revision may also be cached, but it means extra downloads and closure duplication. The guidance is to consume overlays/modules from inputs rather than their `packages`, and to use `inputs.X.inputs.nixpkgs.follows`. — [MRE for "1000 instances of nixpkgs"](https://discourse.nixos.org/t/mre-for-1000-instances-of-nixpkgs-problem/43982)
- **Substituter ordering and defaults.** The default is `substituters = https://cache.nixos.org/`. Caches are tried by priority (lower value wins), and cache.nixos.org has priority 40. `trusted-substituters` lists URLs unprivileged users may add. `require-sigs = true` by default. `narinfo-cache-negative-ttl = 3600`, so a miss is remembered for an hour; set it to 0 to re-check right after CI pushes. — [Nix 2.36 conf-file manual](https://nix.dev/manual/nix/latest/command-ref/conf-file.html)
- **Trust and security.** The manual states: "Adding a user to `trusted-users` is essentially equivalent to giving that user root access to the system." The default is `root` only. The safer pattern is to put personal and community caches in `substituters` / `trusted-public-keys` in NixOS config, or in `trusted-substituters`, rather than making the login user trusted so flakes' `nixConfig` can add caches. — [Nix conf-file manual](https://nix.dev/manual/nix/latest/command-ref/conf-file.html)
- **Magic Nix Cache timeline:**
  - GitHub changed its Actions cache API, so Determinate announced that Magic Nix Cache's free GHA-backed cache would stop working on **Feb 1, 2025**, and recommended the paid FlakeHub Cache. — [Determinate: Magic Nix Cache free tier EOL](https://determinate.systems/posts/magic-nix-cache-free-tier-eol/); [Discourse EOL thread](https://discourse.nixos.org/t/end-of-life-for-the-free-tier-of-the-magic-nix-cache/59306)
  - **June 13, 2025:** Magic Nix Cache v0.1.5 works again. A contributor (jchv) reverse-engineered GitHub's new, undocumented cache API.
  - Limits: it only caches between runs of one workflow in one repo and is not a general binary cache. Its performance is "decent but not great". Because the API is undocumented, it "could end at any time".
  - Determinate still recommends FlakeHub Cache for most uses. The example needs `id-token: write`.
  - Source for the June 2025 points: [Determinate: Bringing back the Magic Nix Cache Action](https://determinate.systems/blog/bringing-back-magic-nix-cache-action)
- Some projects replaced magic-nix-cache-action with `nix-community/cache-nix-action` because it was "actively maintained". — [Aylur/ags PR #697](https://github.com/Aylur/ags/pull/697)
- **cache-nix-action vs cachix-action.** cache-nix-action stores the Nix store in GitHub Actions cache and covers almost the whole store. cachix-action pushes only paths not on cache.nixos.org, to an external cache that the laptop can also use. This comparison is a single-author, machine-translated benchmark. — [Zenn comparison](https://zenn.dev/trifolium/articles/1a2eeca4775e56?locale=en); [cache-nix-action releases](https://github.com/nix-community/cache-nix-action/releases)
- **FlakeHub Cache** is paid-plan only. Determinate offered a one-month trial coupon at the Magic Nix Cache EOL. — [Determinate EOL post](https://determinate.systems/posts/magic-nix-cache-free-tier-eol/); [FlakeHub Cache docs](https://docs.determinate.systems/flakehub/cache)
- **Attic** is a self-hosted cache. Example: Attic on Fly.io, CI builds `.#nixosConfigurations.<host>.config.system.build.toplevel`, then runs `attic push system result -j 2`. The token is written to `/etc/nix/netrc` for private-cache reads. The pinned GitHub Action is `pfzetto/attic-action`, which needs an endpoint, cache name and token and pushes at job end. Note the article is from Jan 2024. — [lgug2z article](https://lgug2z.com/articles/building-and-privately-caching-x86-and-aarch64-nixos-systems-on-github-actions); [attic-action](https://github.com/pfzetto/attic-action)
- **Compression changes relevant to self-hosted / S3 caches:**
  - Lix 2.94 changed the default binary-cache compression from xz to zstd, level 12. — [Lix 2.94 release notes](https://docs.lix.systems/manual/lix/2.94/release-notes/rl-2.94.html)
  - Nix 2.35 uses independent 16 MiB zstd frames, which cuts peak compression memory from about 600 MiB to about 100 MiB for a 1 GiB path. Compression uses up to 4 threads, and `parallel-compression` is on by default for zstd. Uploads start before references finish and go largest-first. `post-build-hook` now runs asynchronously, up to `max-jobs` at once. — [Nix 2.35 release notes](https://raw.githubusercontent.com/NixOS/nix/2.35.0/doc/manual/source/release-notes/rl-2.35.md)

### Inferences
- For a laptop with an unfree-heavy config, the biggest win is a personal cache that CI fills. The likely candidates are unfree firmware/apps, anything with overrides, and third-party flake packages. Cachix has a free tier for public caches, and Attic on cheap object storage is the other route. GHA-cache-only approaches (Magic Nix Cache, cache-nix-action) speed up CI but never help `nh os switch` on the laptop.
- Because of the faster async `post-build-hook` in Nix 2.35+, the classic "post-build-hook pushes to cache" pattern costs less build time than it used to.
- Key hygiene: generate a dedicated signing key for the personal cache. Add only its public key to `trusted-public-keys`, and keep the private key solely as a CI secret.

### Gaps
- No primary source found for an actual cache.nixos.org hit-rate statistic.
- No current (2026) Cachix pricing or free-tier limits were fetched.
- No current Attic maintenance status was fetched. Older reports suggest it is low-activity, but this is unverified.
- I did not confirm whether nixpkgs/Hydra began caching any "unfreeRedistributable" packages in 2025–2026. The petition thread is the only source fetched.
- No numbers on R2/S3 cache cost or latency vs Cachix.

## CI that builds the full NixOS toplevel on GitHub Actions

### Takeaway
Standard GitHub-hosted runners have roughly 14–20 GB of usable disk. That is often too little for a full desktop NixOS toplevel, so free up disk first with `wimpysworld/nothing-but-nix` (65–130 GB) or `easimon/maximize-build-space` (about 95 GB max). Then build `nixosConfigurations.<host>.config.system.build.toplevel`, using nix-fast-build where several outputs exist, and push to Cachix or Attic. The arm64 runners are free for public repos but irrelevant to an x86_64 Framework laptop, except for aarch64 targets.

### Cited Findings
- Building sophisticated NixOS/HM configs in CI often fails with "No space left on device". — [Discourse thread](https://discourse.nixos.org/t/github-actions-ci-error-writing-to-file-no-space-left-on-device/72167)
- **nothing-but-nix:**
  - It turns about 20 GB of free disk into a 65–130 GB `/nix` volume. `hatchet-protocol: 'holster'` gives about 65 GB in about 1 second, and "Rampage" gives up to 130 GB.
  - It purges in the background using `rmz`, which the author says is about 10x faster than `rm`. By contrast, maximize-build-space (about 95 GB max) blocks the job while it runs `rm`.
  - It must run before the Nix installer.
  - Caveat: a commenter reported later Node-based actions failing with "node: command not found".
  - Sources: [Discourse announcement](https://discourse.nixosstag.fcio.net/t/nothing-but-nix-reclaim-130gb-for-nix-in-github-runners/64345); [author blog](https://hn.jakechampion.name/reader/https://wimpysworld.com/posts/nothing-but-nix-github-actions)
- nothing-but-nix reached v9 around January 2026. Changes include relocating TMPDIR to /mnt and /nix, and a minimum-space check. — [Marketplace news, Jan 2026](https://devops-actions.github.io/github-actions-marketplace-news/blog/2026/01/22/nothing-but-nix)
- **Runner specs:**
  - Linux arm64 standard runner: 4 CPU, 16 GB RAM, 14 GB SSD. Label `ubuntu-24.04-arm`, free for public repos, GA August 2025. — [GitHub runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners); [arm64 GA for public repos](https://github.blog/changelog/2025-08-07-arm64-hosted-runners-for-public-repositories-are-now-generally-available/)
  - Since January 2026, arm64 standard runners also run in private repos, with 2 vCPUs, billed against plan minutes. — [GitHub changelog 2026-01-29](https://github.blog/changelog/2026-01-29-arm64-standard-runners-are-now-available-in-private-repositories); [arm64 Linux/Windows GA 2026-09-03](https://github.blog/changelog/2026-09-03-github-actions-arm64-linux-and-windows-runners-are-now-generally-available/)
- **nix-fast-build** runs nix-eval-jobs in parallel and starts builds as soon as each attribute finishes evaluating. It supports `--cachix-cache` and `--attic-cache` uploads and `--skip-cached`. For remote builds, the credentials must exist on the remote machine. — [nix-fast-build](https://github.com/Mic92/nix-fast-build)
- **Atelier** builds `nixosConfigurations.*` and `darwinConfigurations.*` via `config.system.build.toplevel` in GitHub Actions, and pushes to Attic, Cachix and niks3. buildbot-nix and nixbot push to Cachix only; buildbot-nix doesn't work with Lix's nix-eval-jobs. Atelier is a third-party project found in search, not fetched. — [Atelier](https://github.com/stepbrobd/atelier); [buildbot-nix](https://github.com/nix-community/buildbot-nix); [NixOS wiki CI](https://wiki.nixos.org/wiki/Continuous_Integration_(CI))
- **aarch64 via emulation in CI:** `docker/setup-qemu-action` plus `extra-platforms = aarch64-linux` in the installer's `extra-conf`. `boot.binfmt.emulatedSystems` is the NixOS-native equivalent. Use `fail-fast: false` in the matrix. — [lgug2z](https://lgug2z.com/articles/building-and-privately-caching-x86-and-aarch64-nixos-systems-on-github-actions)
- **PR builds:** Magic Nix Cache / GHA cache entries are scoped per repo and workflow. — [Determinate](https://determinate.systems/blog/bringing-back-magic-nix-cache-action)

### Inferences
- **Minimal upgrade path from the current dry-run CI:**
  1. `nothing-but-nix` (holster).
  2. Nix installer.
  3. Cachix or Attic action configured with the signing key.
  4. `nix build .#nixosConfigurations.framework.config.system.build.toplevel`, or `nix-fast-build --skip-cached --cachix-cache …`.
  5. On the laptop, set `narinfo-cache-negative-ttl = 0`, or wait for it to expire, so freshly pushed paths are found.
- **PR builds:** build PR closures but push only from `main`, or push PR results to a separate cache. This keeps untrusted PR code from writing signed paths into the cache the laptop trusts.
- The first CI run will be slow because it compiles everything unfree or overridden. Later runs are mostly substitution.
- `nvd`/`dix` diff output in CI (`dix diff` old new toplevel) can be posted as a PR comment to show what an input bump changes.

### Gaps
- No real wall-clock numbers found for building a full desktop NixOS toplevel on a standard 4-vCPU x86 runner.
- The x86 standard runner's current vCPU and disk figures for private repos were not fetched; only the arm64 spec was confirmed.
- No current figures on GitHub Actions cache size limits per repo for 2026.

## Local build settings (max-jobs, cores, optimise, GC, substituters, timeouts, remote builders)

### Takeaway
Upstream defaults are conservative: `max-jobs = 1` and `cores = 0` (all cores per job). On a multi-core laptop, `max-jobs = auto` with a bounded `cores` speeds up multi-derivation rebuilds at the cost of RAM. Prefer `nix.optimise.automatic` (scheduled) over `auto-optimise-store` (per-build). The `download-buffer-size` advice changed in Nix 2.33: don't raise it any more.

### Cited Findings
- **Defaults in the Nix 2.36 manual:**

  | Setting | Default | Meaning |
  |---|---|---|
  | `max-jobs` | `1` | `auto` = number of CPUs; `0` = no local builds |
  | `cores` | `0` | `0` = all CPUs per build, sets `NIX_BUILD_CORES` |
  | `http-connections` | `25` | `0` = unlimited |
  | `connect-timeout` | `15` s | |
  | `download-buffer-size` | `1048576` (1 MiB) | |
  | `builders-use-substitutes` | `false` | remote builders fetch dependencies from their own substituters |
  | `auto-optimise-store` | `false` | |
  | `min-free` / `max-free` | `0` / unlimited | automatic GC during builds |
  | `keep-outputs` / `keep-derivations` | `false` / `true` | |

  — [Nix conf-file manual (2.36)](https://nix.dev/manual/nix/latest/command-ref/conf-file.html)
- Since Nix 2.31.0 (2025-08-21), `build-cores = 0` auto-detects available cores. — [Nix 2.31 release notes](https://nix.dev/manual/nix/2.33/release-notes/rl-2.31)
- **download-buffer-size:** Nix 2.33.0 (2025-12-09) set the default to 1 MiB and says increasing it is "no longer recommended". The root cause of the "download buffer is full" warning (issue #11728) was fixed with libcurl write pausing, and the change should help on fast connections. Binary cache stores now stream compressed NARs instead of buffering them. — [Nix 2.33 release notes](https://nix.dev/manual/nix/2.33/release-notes/rl-2.33)
- **Nix 2.35.0 (2026-06-22) scheduler and substitution changes:**
  - Build scheduler memory down about 2–8x, and quadratic scheduling fixed.
  - The scheduler no longer blocks on `.narinfo` queries, and narinfo lookups are more concurrent.
  - Concurrent substitutions of the same path are deduplicated.
  - `download-attempts` was renamed `filetransfer-retry-attempts`; the old name is an alias.
  - New `nix store delete --recursive --skip-alive`.
  - Source: [Nix 2.35 release notes](https://raw.githubusercontent.com/NixOS/nix/2.35.0/doc/manual/source/release-notes/rl-2.35.md)
- **auto-optimise-store:**
  - The wiki says per-build optimisation "may slow down builds" and only applies to new files; run `nix-store --optimise` once first. — [NixOS wiki Storage optimization](https://wiki.nixos.org/wiki/Storage_optimization)
  - Users report "noticeable slow down on write operations", and on slow HDDs the slowdown is noticeable for packages with many files. — [Discourse](https://discourse.nixos.org/t/should-i-enable-nix-autooptimisestore-on-my-laptop/12217); [nix-dev 2015](https://nixos.org/nix-dev/2015-February/016180.html)
  - The `nix.optimise.automatic` service runs at nice 19 with idle CPU/IO scheduling. — [nixpkgs commit](https://code.ornl.gov/nix/nixpkgs/-/commit/1e329c89aa3bbe93c75af24f8206227cf01d9f86); [nix.optimise options](https://mynixos.com/options/nix.optimise)
- **nh clean** extends nix-collect-garbage with gcroot cleanup, profile targeting and time-based retention. The NixOS module can schedule it, e.g. `programs.nh.clean.extraArgs = "--keep-since 4d --keep 3"`. — [nix-community/nh](https://github.com/nix-community/nh)
- **Remote builders:** with `builders-use-substitutes = true`, remote builders fetch dependencies from their own substituters instead of waiting for the local machine to upload them. — [Nix conf-file manual](https://nix.dev/manual/nix/latest/command-ref/conf-file.html)

### Inferences
- **Suggested starting point for a Framework laptop.** Assumptions: 8–16 cores and 32–64 GB RAM; tune to the actual hardware.
  - `max-jobs = "auto"`, `cores = 4`, or `max-jobs = 4`, `cores = 0`. Bounding `max-jobs × cores` limits OOM risk on big C++/Rust builds.
  - `nix.optimise.automatic = true`, leaving `auto-optimise-store` off.
  - `programs.nh.clean` with `--keep 3–5 --keep-since 7d`.
  - Leave `download-buffer-size` at its default on Nix ≥ 2.33.
  - Optionally `connect-timeout = 5` so an unreachable personal cache fails fast. This is an inference: the default is 15 s per connection.
- `min-free` / `max-free` (e.g., 5 GiB / 20 GiB) can prevent full-disk failures during big rebuilds. Sizing is an inference.
- `keep-outputs = true` with `keep-derivations = true` keeps build dependencies, avoiding re-downloads for dev shells at the cost of disk.

### Gaps
- No modern benchmark of auto-optimise-store overhead on NVMe.
- No source measuring `http-connections` tuning benefits.
- Sandbox performance cost was not researched. Sandboxing is default-on on Linux, and disabling it is not advisable.

## Evaluation performance (measuring, common slowdowns, Determinate / Lix / upstream)

### Takeaway
NixOS evaluation itself has become much slower over the years: an ec2 closure went from about 0.4 s to about 3 s from 15.09 to 25.05, while the Nix evaluator got faster. In personal flakes, the biggest self-inflicted cost is multiple `import nixpkgs` instantiations from inputs. Upstream Nix 2.35 (June 2026) shipped lazy source trees and mimalloc, a 5–12% eval speedup. Determinate Nix has had lazy trees since 3.5 (May 2025) and parallel eval since 3.11 (Sept 2025), defaulting to all cores since 3.16.3 (Mar 2026). Parallel eval mainly helps multi-output commands (`flake check`/`show`/`search`/`eval --json`), not a single toplevel build.

### Cited Findings
- **Eelco Dolstra (June 2, 2025):**
  - `nixos.closures.ec2` eval rose from about 0.4 s (NixOS 15.09) to about 3 s (25.05). Nix improved, but NixOS slowed faster, and daemon overhead is "much more pronounced".
  - Infinisil measured 3.25 s vs 5.2 s for a newer nixpkgs, with `by-name` accounting for about 100–150 ms.
  - Identified hotspots: docs-generation source filtering, and by-name overlay attribute merging.
  - Profiling recipe: `GC_INITIAL_HEAP_SIZE=8g nix-instantiate … --eval-profiler flamegraph --eval-profiler-frequency 10000`.
  - Source: [Discourse: evaluation times over the years](https://discourse.nixos.org/t/a-look-at-nixos-nixpkgs-evaluation-times-over-the-years/65114)
- **Multiple nixpkgs instantiations:** Nix does not cache the result of `import nixpkgs {...}`, so even identical calls are evaluated separately. A 100x increase in `import nixpkgs` calls led to about 10x peak memory. Aggregating flakes should consume overlays, not packages. — [MRE thread](https://discourse.nixos.org/t/mre-for-1000-instances-of-nixpkgs-problem/43982); [original zimbatm thread, 2022](https://discourse.nixos.org/t/1000-instances-of-nixpkgs/17347)
- **Upstream Nix 2.35.0 (2026-06-22):**
  - Flake source trees are no longer eagerly copied to the store; they are copied only if `outPath` ends up in a derivation (lazy trees).
  - `fetchTarball` is lazy too, and fetching/unpacking a nixpkgs tarball is about 2x faster with less disk.
  - mimalloc is linked by default, giving 5–12% wall-clock on eval workloads up to full NixOS configs.
  - Git `revCount` is lazy.
  - No parallel evaluation is mentioned.
  - Source: [Nix 2.35 release notes](https://raw.githubusercontent.com/NixOS/nix/2.35.0/doc/manual/source/release-notes/rl-2.35.md)
- **Determinate lazy trees:** merged as an opt-in feature preview in 3.5.x (May 2025) with `lazy-trees = true`. In an example `stdenv` eval of a Nixpkgs checkout, wall time went from about 11 s to about 3.5 s. — [Determinate 3.5.1 notes](https://manual.determinate.systems/release-notes-determinate/rl-3.5.1); [Discourse: Determinate Nix 3.5 lazy trees](https://discourse.nixos.org/t/determinate-nix-3-5-introducing-lazy-trees/64350)
- **Determinate parallel eval:**
  - Introduced in 3.11.x (Sept 2025) for `nix search`, `nix flake check`, `nix flake show`, `nix eval --json`, plus `builtins.parallel`, which needs the `parallel-eval` experimental feature. Claims "5x or more in some scenarios" and "cut in half or more in many real-world cases". — [Determinate 3.11.0 notes](https://manual.determinate.systems/release-notes-determinate/v3.11.0); [docs: parallel eval](https://docs.determinate.systems/determinate-nix/parallel-eval/); [changelog 3.11.1](https://determinate.systems/blog/changelog-determinate-nix-3111)
  - Version discrepancy: the 3.11.0 notes and the 3.11.1 blog differ on the exact release.
  - Earlier prototype benchmarks on a Ryzen 5900X: `nix flake show` 23.70 s → 5.77 s with 12 threads (4.1x); `nix search` 11.82 s → 3.88 s with 16 threads (3.0x). "Factor 3–4 typical." That post said parallel eval of single NixOS configs was future work. — [Determinate: parallel Nix eval](https://determinate.systems/blog/parallel-nix-eval)
  - 3.16.3 (Mar 2026) raised the default `eval-cores` from 1 to all cores. — [changelog 3.16.3](https://determinate.systems/blog/changelog-determinate-nix-3163)
  - 3.21.7: faster `nix search`. — [changelog 3.21.7](https://determinate.systems/blog/changelog-determinate-nix-3-21-7)
  - 3.23.3 (Oct 2026): "fiber-based parallel evaluation" and "baked flakes" that "require almost no evaluation". Details are only from a summary post. — [Discourse link post](https://discourse.nixos.org/t/determinate-nix-changelog-security-fixes-opentelemetry-tracing-baked-flakes-fiber-based-parallel-evaluation-and-more/80652.md)
- **Lix:**
  - 2.93 (May 2025): async (KJ) runtime work; CA derivations deprecated. — [Lix 2.93](https://lix.systems/blog/2025-05-06-lix-2.93-release/)
  - 2.94 (Nov 2025): evaluator rework, performance improvements, Cap'n Proto RPC. Lix's nix-eval-jobs gained `--no-instantiate` for large evals. — [Lix 2.94](https://lix.systems/blog/2025-11-18-lix-2.94-release/)
  - 2.95 (Mar 2026). — [Lix 2.95](https://lix.systems/blog/2026-03-25-lix-2.95-release)
  - No published head-to-head benchmark against Nix or Determinate was found.
- **Talks:** NixCon 2025 had a talk "Embarrassingly parallel evaluations". — [media.ccc.de](https://app.media.ccc.de/v/nixcon2025-56394-embarrassingly-parallel)

### Inferences
- **Measuring eval for the laptop:**
  - `time nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath --no-eval-cache`.
  - Add `NIX_SHOW_STATS=1` for thunk, allocation and GC counts.
  - Use `--eval-profiler flamegraph` (per the Dolstra thread) to find hot modules.
  - Comparing `nix eval` with and without each third-party module isolates expensive inputs.
- **Fixes in order:**
  1. `follows` for every input's nixpkgs.
  2. Use inputs' `overlays`/`nixosModules` instead of `inputs.X.packages.${system}`, which instantiates X's own nixpkgs.
  3. Avoid `import nixpkgs` inside modules; use `pkgs` or `pkgs.extend`.
  4. Avoid IFD.
- Parallel eval mostly won't speed a single `nixos-rebuild`, though it may help `nix flake check` in CI. Lazy trees (upstream ≥ 2.35 or Determinate) help every rebuild of a git-tracked flake by not copying the repo to the store.
- The flake eval cache does not apply to `nixos-rebuild` builds of a dirty tree, so committing before rebuild maximizes cache use. This is inference, not verified in a fetched source.

### Gaps
- `NIX_SHOW_STATS` output format and the eval cache's behaviour on dirty trees were not verified against 2026 docs.
- Whether upstream Nix has merged parallel eval (as of 2.36) is not confirmed; it is absent from the 2.35 notes.
- No benchmark of Lix vs Nix 2.35 vs Determinate on a NixOS toplevel was found.

## Tooling to understand rebuilds (nom, nvd/dix, nh, nix-tree, nix-diff, why-depends)

### Takeaway
`nh os switch` bundles nix-output-monitor (live build tree) with a dix closure diff (it formerly used nvd) and a confirmation prompt. Use nix-diff to explain why two derivations differ, which is the key tool for finding what triggered a mass rebuild.

### Cited Findings
- `nh os` reimplements nixos-rebuild(-ng) and adds build-tree display via nix-output-monitor, diffs via dix, and confirmation. `nixos-rebuild switch --flake .#host` maps to `nh os switch . -H host`. — [nix-community/nh](https://github.com/nix-community/nh)
- dix is a Rust rewrite of nvd with better version diffing, e.g. `dix diff <old-gen> /run/current-system`. — [dix README](https://raw.githubusercontent.com/manic-systems/dix/main/README.md); [docs.rs dix 2.0.0](https://docs.rs/crate/dix/2.0.0)
- nvd shows how package versions change when nixpkgs updates. — [nvd Discourse thread](https://discourse.nixos.org/t/nvd-simple-nix-nixos-version-diff-tool/12397)
- nix-diff "explain[s] why two Nix derivations differ". — [Hackage nix-diff](https://hackage.haskell.org/package/nix-diff)

### Inferences
- **Mass-rebuild detection workflow:**
  1. Before switching, run `nix build .#…toplevel --dry-run`; it lists "will be built" vs "will be fetched".
  2. A long "will be built" list after a nixpkgs bump points to an override or overlay.
  3. Run `nix-diff` between the cached upstream drv and your drv for an early package (e.g. a dependency of glibc) to find the changed input.
- Use `nix why-depends /run/current-system <path>` and `nix-tree` to find what pulls large paths into the closure.

### Gaps
- nix-tree, nix-output-monitor and `nix why-depends` docs were not fetched in this pass; usage above is from general knowledge and unverified here.

## Reducing closure size and rebuild triggers

### Takeaway
Rebuild triggers come from changes in the dependency graph. Overriding or overlaying a low-level package (glibc, openssl, systemd, mesa, Python), or setting global `nixpkgs.config` flags that alter derivations (`cudaSupport`, some `*Support` flags), invalidates cache.nixos.org for everything downstream and forces local compiles.

### Cited Findings
- `cudaSupport = true` makes packages like PyTorch and MAGMA non-cached on cache.nixos.org. — [NixOS wiki CUDA](https://wiki.nixos.org/wiki/CUDA)
- Building documentation is a measurable cost: pennae's change splitting the options-doc build cut system manual build time by about 80%, and docs source filtering is an eval hotspot. — [Dolstra thread](https://discourse.nixos.org/t/a-look-at-nixos-nixpkgs-evaluation-times-over-the-years/65114)

### Inferences
- **Practical rules:**
  - Scope overrides to leaf packages via `pkgs.foo.override` used only where needed, rather than global overlays on core libraries.
  - Pin third-party inputs with `follows` so they share your nixpkgs and its cached outputs.
  - Avoid global `cudaSupport` / `rocmSupport`.
  - Disabling `documentation.nixos.enable`, `documentation.man.generateCaches` etc. reduces eval and build time and closure size, at the cost of offline docs.
  - Trim fonts, locales (`i18n.supportedLocales`) and `environment.defaultPackages`.
  - Use `nix path-info -rsSh /run/current-system | sort -k3 -h` to find large paths.
- These are standard community practices; specific measured savings were not found in fetched sources.

### Gaps
- No sourced numbers on closure size savings from disabling docs, locales or fonts.
- `documentation.*` option names and effects, and `i18n.supportedLocales`, were not verified against current NixOS manual pages in this pass.
