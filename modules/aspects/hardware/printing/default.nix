{
  # Printing through CUPS and scanning through SANE, with the Brother drivers.
  flake.modules.nixos.printing = {pkgs, ...}: {
    services.printing = {
      enable = true;
      drivers = with pkgs; [
        brlaser
      ];
    };

    # SANE scanner support
    hardware.sane = {
      enable = true;
      extraBackends = [pkgs.brscan4];
    };

    environment.systemPackages = [
      pkgs.naps2 # Scanning
    ];
  };
}
