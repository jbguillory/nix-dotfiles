# CLI tools as Nix packages: the Mac's Homebrew `brews` list plus the Mac's
# nix systemPackages. Used on NixOS now; the Mac can switch to this list
# later and drop the matching brews.
#
# Left out on purpose (macOS-only or replaced by Nix): asdf, displayplacer,
# screenresolution, kat (not in nixpkgs), twofctl (Mac only).
pkgs:
with pkgs;
[
  # shell / general
  atuin
  bash
  bat
  carapace
  curl
  direnv
  eza
  fastfetch
  fzf
  glow
  jp2a
  jq
  mpv
  nnn
  nushell
  pastel
  poppler-utils
  ripgrep
  sshs
  starship
  tmux
  tmuxinator
  trash-cli
  wget
  yq-go
  zoxide
  zsh

  # dev
  git
  glab
  go
  go-task
  nodejs
  python3
  earthly

  # kubernetes
  crane
  dive
  fluxcd
  hubble
  k9s
  krew
  kubectl
  kubectx
  kubelogin # Azure kubelogin
  kubelogin-oidc
  kubernetes-helm
  helmfile
  kustomize
  talhelper
  talosctl
  velero

  # cloud / infra
  awscli2
  azure-cli
  azure-storage-azcopy
  (google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ])
  pulumi
  terraform
  vault

  # security / secrets
  age
  bitwarden-cli
  clamav
  sops
  trivy
  yara

  # misc
  acme-sh
  pmtiles
  spotify-player
  unbound
]
