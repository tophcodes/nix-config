# Blue Yeti (046d:0ab7) initializes its audio endpoints in a broken state on cold boot
# because snd-usb-audio loads ~2s after the device enumerates. Toggling authorized
# forces a USB rebind on a clean device, mimicking unplug/replug.
# Triggered by udev when the ALSA card appears (snd-usb-audio already bound at that point).
{
  flake.modules.nixos.blue-yeti = {pkgs, ...}: {
    services.udev.extraRules = ''
      # Blue Yeti: trigger reset once ALSA card appears (snd-usb-audio has bound)
      ACTION=="add", SUBSYSTEM=="sound", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="0ab7", TAG+="systemd", ENV{SYSTEMD_WANTS}="blue-yeti-reset.service"
    '';

    systemd.services.blue-yeti-reset = {
      description = "Reset Blue Yeti USB mic to fix cold-boot initialization";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = pkgs.writeShellScript "blue-yeti-reset" ''
          sleep 1
          for dev in /sys/bus/usb/devices/*/; do
            [ -f "$dev/idVendor" ] || continue
            vendor=$(cat "$dev/idVendor" 2>/dev/null)
            product=$(cat "$dev/idProduct" 2>/dev/null)
            if [ "$vendor" = "046d" ] && [ "$product" = "0ab7" ]; then
              echo 0 > "$dev/authorized"
              sleep 0.5
              echo 1 > "$dev/authorized"
              break
            fi
          done
        '';
      };
    };
  };
}
