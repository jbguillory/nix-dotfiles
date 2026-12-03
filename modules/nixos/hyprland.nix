# System side of the Hyprland desktop: compositor, login screen, audio,
# portals (screen sharing), fonts, keyring. The keybindings and bar live in
# home/linux/hyprland.nix.
{ config, pkgs, ... }:
let
  sessions = config.services.displayManager.sessionData.desktops;
in
{
  programs.hyprland = {
    enable = true;
    # Run Hyprland under UWSM so systemd user services (waybar, hypridle,
    # nm-applet, ...) start and stop with the session.
    withUWSM = true;
  };

  # Lock screen needs a PAM service.
  programs.hyprlock.enable = true;

  # Fallback desktop for the first few weeks, in case screen sharing or
  # docking misbehaves under Hyprland mid-meeting. Pick it at the login screen.
  # Remove these two lines once Hyprland has proven itself.
  services.desktopManager.gnome.enable = true;
  services.gnome.core-apps.enable = false;

  # Minimal text login screen; lists both Hyprland and GNOME sessions.
  services.greetd = {
    enable = true;
    settings.default_session.command =
      "${pkgs.tuigreet}/bin/tuigreet --time --remember --remember-session"
      + " --sessions ${sessions}/share/wayland-sessions:${sessions}/share/xsessions";
  };

  # Screen sharing (Slack, Meet, Zoom) goes through xdg-desktop-portal-hyprland,
  # which programs.hyprland adds. The GTK portal handles file pickers.
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  # Secrets storage for Slack, VS Code, browsers.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  services.blueman.enable = true;
  hardware.graphics.enable = true;

  # Electron apps (Slack, VS Code, Obsidian) run natively on Wayland.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Same fonts as the Mac casks.
  fonts.packages = with pkgs.nerd-fonts; [
    fira-code
    victor-mono
    roboto-mono
  ];
}
