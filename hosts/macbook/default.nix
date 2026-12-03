# nix-darwin system configuration for the MacBook Pro.
# Moved verbatim out of flake.nix; behaviour is unchanged.
{ pkgs, self, ... }:
{
  environment.systemPackages = with pkgs; [
    direnv
    zoxide
    google-chrome
    brave
    go
    python3
    age
    dive
    sops
    terraform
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
      "/Applications/Slack.app"
      "/Applications/Firefox.app"
      "${pkgs.brave}/Applications/Brave Browser.app"
      "${pkgs.google-chrome}/Applications/Google Chrome.app"
      "/Applications/Gather.app"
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
      "docker"
      "font-fira-code-nerd-font"
      "font-victor-mono-nerd-font"
      "gather"
      "google-chrome"
      "kitty"
      "slack"
      "appgate-sdp-client"
      "visual-studio-code"
      "claude-code"
      "discord"
      "nordlayer"
      "windows-app"
      "macropower/tap/kat"
      "gcloud-cli"
      "azure-cli" # moved from formula to cask upstream
    ];
    brews = [
      "atuin"
      "bat"
      "bash"
      "curl"
      "direnv"
      "eza"
      "fzf"
      "git"
      "gnupg" # commit signing; was only installed as a dependency of poppler
      "glab"
      "jq"
      "k9s"
      "ripgrep"
      "starship"
      "helm"
      "fluxcd/tap/flux"
      "krew"
      "kubernetes-cli"
      "azure/kubelogin/kubelogin"
      "pulumi"
      "python"
      "velero"
      "earthly/earthly/earthly"
      "azcopy"
      "crane"
      "go"
      "hubble"
      "yq"
    ];
    taps = [
      "nikitabobko/tap"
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
