{
  # ZSA keyboards (Moonlander): udev access for flashing, and the flashing and
  # layout tools.
  flake.modules.nixos.zsa = {pkgs, ...}: {
    hardware.keyboard.zsa.enable = true;

    environment.systemPackages = with pkgs; [
      wally-cli
      keymapp
    ];
  };
}
