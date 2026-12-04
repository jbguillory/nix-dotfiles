# Disable the fingerprint reader while the lid is closed and an external
# display is connected (docked), so login and sudo don't wait on a sensor you
# can't reach. Copied from fzakaria/nix-home (modules/nixos/fprint-laptop-lid.nix).
#
# The reader is the Goodix 27c6:609c on USB port 1-4 on the Framework 13.
# If yours differs, find it with `lsusb -t` and adjust `usbPort` below.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.disable-fingerprint-reader-on-laptop-lid;
  usbPort = "1-4";
  laptop-lid = pkgs.writeShellScript "laptop-lid" ''
    lock=/var/lock/fingerprint-reader-disabled

    # match for either display port or hdmi port
    if grep -Fq closed /proc/acpi/button/lid/LID0/state &&
       (grep -Fxq connected /sys/class/drm/card*-DP-*/status ||
        grep -Fxq connected /sys/class/drm/card*-HDMI-*/status)
    then
      touch "$lock"
      echo 0 > /sys/bus/usb/devices/${usbPort}/authorized
    elif [ -f "$lock" ]
    then
      echo 1 > /sys/bus/usb/devices/${usbPort}/authorized
      rm "$lock"
    fi
  '';
in
{
  options.services.disable-fingerprint-reader-on-laptop-lid.enable = lib.mkEnableOption "disabling the fingerprint reader when the laptop lid is closed while docked";

  config = lib.mkIf cfg.enable {
    services.acpid = {
      enable = true;
      lidEventCommands = "${laptop-lid}";
    };

    systemd.services.fingerprint-laptop-lid = {
      description = "Disable fingerprint reader when laptop lid closes";
      serviceConfig.ExecStart = laptop-lid;
      wantedBy = [
        "multi-user.target"
        "suspend.target"
      ];
      after = [ "suspend.target" ];
    };
  };
}
