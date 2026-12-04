# Hyprland desktop, translated from my old AeroSpace config (macOS; see git
# history for home/aerospace/aerospace.toml) so the
# same keys do the same things:
#
#   AeroSpace                       Hyprland
#   alt-1..4                        workspace 1..4
#   alt-shift-1..4                  move window to 1..4 (focus follows)
#   alt-v / alt-c / alt-a           workspace V/C/A; launches Firefox/Slack/Chrome
#                                   if the workspace is empty
#   alt-h/j/k/l, alt-shift-h/j/k/l  focus / move window
#   alt-f, alt-ctrl-f               fullscreen, toggle floating
#   alt-slash                       toggle split direction (tiles)
#   alt-comma                       toggle tabbed group (closest to accordion)
#   alt-tab                         previous workspace
#   alt-m                           "minimize" to a hidden scratch workspace
#                                   (alt-shift-m shows/hides it)
#   workspace A on built-in screen  workspace A pinned to eDP-1
#
# New on Linux: alt-Return terminal, alt-space launcher, alt-q close window,
# super-l lock, Print screenshot (region to clipboard).
#
# To use the Super key instead of Alt, change "$mod" below.
# After the first login, run `hyprctl configerrors` to catch any option that
# changed name in a newer Hyprland release.
{ pkgs, ... }:
let
  numbered = [
    "1"
    "2"
    "3"
    "4"
  ];
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    # Use the Hyprland and portal packages from the NixOS module.
    package = null;
    portalPackage = null;
    # UWSM (set in modules/nixos/hyprland.nix) manages the systemd session.
    systemd.enable = false;
    # Hyprland now defaults to Lua config; `settings` below is written for the
    # classic hyprlang format, so pin it rather than flip silently later.
    configType = "hyprlang";

    settings = {
      "$mod" = "ALT";
      "$terminal" = "kitty";
      "$menu" = "fuzzel";

      monitor = [ ",preferred,auto,auto" ];

      general = {
        gaps_in = 5; # AeroSpace inner gap 10 = 5 on each side
        gaps_out = 10;
        border_size = 2;
        layout = "dwindle";
      };

      decoration.rounding = 8;

      input = {
        kb_layout = "us";
        # Matches the Mac setting com.apple.swipescrolldirection = false.
        touchpad.natural_scroll = false;
      };

      misc = {
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
      };

      # Named app workspaces: switching to an empty one launches its app.
      workspace = [
        "name:V, on-created-empty:firefox"
        "name:C, on-created-empty:slack"
        "name:A, monitor:eDP-1, on-created-empty:google-chrome-stable"
      ];

      bind = [
        "$mod, V, workspace, name:V"
        "$mod, C, workspace, name:C"
        "$mod, A, workspace, name:A"

        "$mod, H, movefocus, l"
        "$mod, J, movefocus, d"
        "$mod, K, movefocus, u"
        "$mod, L, movefocus, r"
        "$mod SHIFT, H, movewindow, l"
        "$mod SHIFT, J, movewindow, d"
        "$mod SHIFT, K, movewindow, u"
        "$mod SHIFT, L, movewindow, r"

        "$mod, F, fullscreen, 0"
        "$mod CTRL, F, togglefloating"
        "$mod, slash, layoutmsg, togglesplit"
        "$mod, comma, togglegroup"
        "$mod, bracketright, changegroupactive, f"
        "$mod, bracketleft, changegroupactive, b"
        "$mod, Tab, workspace, previous"

        "$mod, M, movetoworkspacesilent, special:minimized"
        "$mod SHIFT, M, togglespecialworkspace, minimized"

        "$mod, Return, exec, $terminal"
        "$mod, space, exec, $menu"
        "$mod, Q, killactive"
        "SUPER, L, exec, loginctl lock-session"
        ", Print, exec, grim -g \"$(slurp)\" - | wl-copy"
      ]
      ++ map (n: "$mod, ${n}, workspace, ${n}") numbered
      ++ map (n: "$mod SHIFT, ${n}, movetoworkspace, ${n}") numbered;

      # Media / brightness keys (repeat while held, work on the lock screen).
      bindel = [
        ", XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
        ", XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
        ", XF86MonBrightnessUp, exec, brightnessctl set 5%+"
        ", XF86MonBrightnessDown, exec, brightnessctl set 5%-"
      ];
      bindl = [
        ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
        ", XF86AudioPlay, exec, playerctl play-pause"
        ", XF86AudioNext, exec, playerctl next"
        ", XF86AudioPrev, exec, playerctl previous"
      ];

      # Mouse: alt + drag to move / resize windows.
      bindm = [
        "$mod, mouse:272, movewindow"
        "$mod, mouse:273, resizewindow"
      ];
    };
  };

  # Top bar.
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "clock" ];
      modules-right = [
        "pulseaudio"
        "network"
        "bluetooth"
        "battery"
        "tray"
      ];
      clock.format = "{:%a %b %d  %H:%M}";
      battery.format = "bat {capacity}%";
      network.format-wifi = "{essid}";
      network.format-disconnected = "offline";
    };
  };

  # Lock screen + idle: lock after 5 min, screen off after 5.5, suspend after 15.
  programs.hyprlock.enable = true;
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        {
          timeout = 300;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 330;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on";
        }
        {
          timeout = 900;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };

  # Notifications, launcher, tray applets.
  services.mako.enable = true;
  programs.fuzzel.enable = true;
  services.network-manager-applet.enable = true;
  services.blueman-applet.enable = true;

  home.packages = with pkgs; [
    brightnessctl
    grim
    playerctl
    pavucontrol
    slurp
    wl-clipboard
  ];
}
