# nix-darwin system configuration for the MacBook Pro.
# Moved verbatim out of flake.nix; behaviour is unchanged.
{ pkgs, self, ... }:
{
  environment.systemPackages = with pkgs; [
    direnv
    zoxide
    sshs
    glow
    nushell
    carapace
    obsidian
    google-chrome
    brave
    direnv
    go
    python3
    age
    dive
    nodejs
    sops
    talosctl
    talhelper
    terraform
    trivy
    sketchybar
    awscli2
    go-task
    pkgs.twofctl
    kubectx
    kubelogin-oidc
  ];
  nix.settings.experimental-features = "nix-command flakes";
  programs.zsh.enable = true;
  system.configurationRevision = self.rev or self.dirtyRev or null;
  system.stateVersion = 4;
  nixpkgs.hostPlatform = "aarch64-darwin";
  users.users."john.guillory".home = "/Users/john.guillory";
  home-manager.backupFileExtension = "backup";
  ids.gids.nixbld = 350;
  system.primaryUser = "john.guillory";
  nixpkgs.config.allowUnfree = true;

  system.defaults = {
    dock.autohide = true;
    dock.mru-spaces = false;
    finder.AppleShowAllExtensions = true;
    finder.FXPreferredViewStyle = "clmv";
    dock.persistent-apps = [
      "/System/Applications/Launchpad.app"
      "/Applications/Spotify.app"
      "/Applications/Slack.app"
      "/Applications/Firefox.app"
      "${pkgs.brave}/Applications/Brave Browser.app"
      "${pkgs.google-chrome}/Applications/Google Chrome.app"
      "/Applications/Gather.app"
      "${pkgs.obsidian}/Applications/Obsidian.app"
      "${pkgs.vscode}/Applications/Visual Studio Code.app"
      "/Applications/kitty.app"
      "/System/Applications/Mail.app"
      "/System/Applications/Calendar.app"
    ];
    screencapture.location = "~/Pictures/screenshots";
  };
  system.activationScripts.postActivation.text = ''
  /usr/bin/sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" \
  "INSERT OR REPLACE INTO access VALUES('kTCCServiceAppleEvents','com.microsoft.VSCode',0,2,4,1,NULL,NULL,0,'UNUSED',NULL,0,1);" 2>/dev/null || true

  # gke-gcloud-auth-plugin is a gcloud component, not a brew package; install it into the gcloud-cli cask
  if [ -x /opt/homebrew/bin/gcloud ] && \
     [ "$(sudo -u john.guillory /opt/homebrew/bin/gcloud components list --filter=id:gke-gcloud-auth-plugin --format='value(state.name)' 2>/dev/null)" != "Installed" ]; then
    sudo -u john.guillory /opt/homebrew/bin/gcloud components install gke-gcloud-auth-plugin --quiet || true
  fi
  '';

  homebrew = {
    enable = true;
    casks = [
      "nikitabobko/tap/aerospace"
      "firefox"
      "bitwarden"
      "docker"
      "font-fira-code"
      "font-fira-code-nerd-font"
      "font-victor-mono-nerd-font"
      "font-roboto-mono-nerd-font"
      "gather"
      "google-chrome"
      "google-drive"
      "kitty"
      "slack"
      "spotify"
      "sf-symbols"
      "appgate-sdp-client"
      "adobe-acrobat-reader"
      "visual-studio-code"
      "claude-code"
      "discord"
      "nordlayer"
      "windows-app"
      "macropower/tap/kat"
      "gcloud-cli"
      "azure-cli" # moved from formula to cask upstream
      "libreoffice"
    ];
    brews = [
      "atuin"
      "asdf"
      "bat"
      "bitwarden-cli"
      "bash"
      "curl"
      "direnv"
      "eza"
      "fzf"
      "git"
      "glab"
      "glow"
      "jq"
      "jp2a"
      "k9s"
      "mpv"
      "fastfetch" # neofetch was removed from Homebrew
      "nnn"
      "pastel"
      "poppler"
      "ripgrep"
      "spotify_player"
      "starship"
      "tmux"
      "tmuxinator"
      "trash-cli"
      "zsh"
      "helm"
      "helmfile"
      "fluxcd/tap/flux"
      "krew"
      "displayplacer"
      "kubernetes-cli"
      "clamav"
      "yara"
      "pmtiles"
      "screenresolution"
      "azure/kubelogin/kubelogin"
      "pulumi"
      "python"
      "wget"
      "kustomize"
      "hashicorp/tap/vault"
      "velero"
      "earthly/earthly/earthly"
      "acme.sh"
      "azcopy"
      "crane"
      "go"
      "hubble"
      "unbound"
      "yq"
    ];
    taps = [
      "nikitabobko/tap"
      "koekeishiya/formulae"
      "smudge/smudge"
      "FelixKratz/formulae"
      "hashicorp/tap"
      "fluxcd/tap"
      "azure/kubelogin"
      { name = "earthly/earthly"; clone_target = "https://github.com/earthly/homebrew-earthly"; }
      { name = "macropower/tap"; clone_target = "https://github.com/macropower/homebrew-tap"; }
    ];
    onActivation.cleanup = "uninstall";
    onActivation.autoUpdate = true;
    onActivation.upgrade = true;
  };
}
