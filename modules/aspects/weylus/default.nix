{
  # Weylus: a tablet or phone as a graphics tablet and touch screen for this
  # desktop, through userspace input emulation.
  #
  # Needs the `user` aspect for `fleet.user`.
  flake.modules.nixos.weylus = {config, ...}: {
    programs.weylus.users = [config.fleet.user.name];

    # Input emulation from userspace.
    hardware.uinput.enable = true;
  };
}
