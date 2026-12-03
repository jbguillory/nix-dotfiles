# macOS-only home-manager config (moved out of home.nix unchanged).
{ lib, ... }:
{
  home.file = {
    ".config/aerospace".source = ./aerospace;
    ".config/sketchybar".source = ./sketchybar;
  };

  home.activation.systemDarkMode = lib.hm.dag.entryAfter ["writeBoundary"] ''
    /usr/bin/defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"
  '';
  home.activation.mouseSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    /usr/bin/defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
  '';
  home.activation.notificationSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    /usr/bin/defaults write com.apple.notificationcenterui NSUserNotificationAlertStyle -string "banner"
    /usr/bin/killall NotificationCenter 2>/dev/null || true
  '';

  # mkAfter keeps this at the end of PATH, where it was before the split.
  home.sessionPath = lib.mkAfter [
    "/opt/homebrew/share/google-cloud-sdk/bin" # gcloud components, e.g. gke-gcloud-auth-plugin
  ];
}
