# CLI tools as Nix packages: the Mac's Homebrew `brews` list plus the Mac's
# nix systemPackages. Used on NixOS now; the Mac can switch to this list
# later and drop the matching brews.
#
# Left out on purpose (macOS-only or replaced by Nix): asdf, displayplacer,
# screenresolution, kat (not in nixpkgs), twofctl (Mac only).
#
# Also left out: tools with no use in shell history (Feb-Dec 2026): acme-sh,
# bitwarden-cli, clamav, fastfetch, glow, helmfile, jp2a, kustomize,
# mpv, nnn, nodejs, nushell, pastel, pmtiles, poppler-utils, spotify-player,
# sshs, talhelper, talosctl, tmux, tmuxinator, trash-cli, trivy, unbound,
# vault, wget, yara. Run any of them on demand with comma: `, <cmd>`.
# Kept although never typed: bat (it is $PAGER), ripgrep (lazyvim and Claude
# search with it), kubelogin/kubelogin-oidc (called by kubeconfigs), age (to
# create sops keys).
pkgs:
with pkgs;
[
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
  go
  go-task
  python3
  earthly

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
