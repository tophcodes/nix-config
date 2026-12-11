{
  # OpenRGB for the RGB lighting of the mainboard, RAM and peripherals.
  flake.modules.nixos.openrgb = {pkgs, ...}: {
    services.hardware.openrgb.enable = true;

    environment.systemPackages = [pkgs.openrgb-with-all-plugins];
  };
}
