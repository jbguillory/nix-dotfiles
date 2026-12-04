# CLI tools. Carried over from the old Mac setup (Homebrew + nix-darwin).
#
# Left out on purpose: macOS-only tools (displayplacer, screenresolution),
# asdf (Nix replaces it), kat (not in nixpkgs), and work-only CLIs from
# private sources.
#
# Also left out: tools with no use in shell history (Feb-Dec 2026): acme-sh,
# bitwarden-cli, clamav, fastfetch, glow, helmfile, jp2a, kustomize,
# mpv, nnn, nodejs, nushell, pastel, pmtiles, poppler-utils, spotify-player,
# sshs, talhelper, talosctl, tmux, tmuxinator, trash-cli, trivy, unbound,
# vault, wget, yara. Run any of them on demand with comma: `, <cmd>`.
# Kept although never typed: bat (it is $PAGER), ripgrep (lazyvim and Claude
# search with it), kubelogin/kubelogin-oidc (called by kubeconfigs), age (to
# create sops keys).
pkgs: with pkgs; [
  # shell / general
  atuin
  bash
  bat
  carapace
  curl
  lsof
  openssl
  direnv
  eza
  fzf
  jq
  ripgrep
  starship
  yq-go
  zoxide
  zsh

  # dev
  git
  glab
  forgejo-cli # `fj`, the Forgejo CLI (gh is programs.gh in git.nix)
  go
  go-task
  python3
  earthbuild # community fork of the discontinued earthly; still provides `earthly`

  # kubernetes
  crane
  dive # used by the k9s image plugin (home/k9s/plugins.yaml)
  fluxcd
  hubble
  k9s
  krew
  kubectl
  kubectx
  kubelogin # Azure kubelogin
  kubelogin-oidc
  kubernetes-helm
  velero

  # cloud / infra
  awscli2
  azure-cli
  azure-storage-azcopy
  (google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ])
  pulumi
  terraform

  # security / secrets
  age
  sops

]
