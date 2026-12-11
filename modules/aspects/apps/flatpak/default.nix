{inputs, ...}: {
  # Flatpak for the applications nixpkgs does not carry in a working state.
  flake.modules.nixos.flatpak = {
    imports = [inputs.flatpak.nixosModules.nix-flatpak];

    services.flatpak = {
      enable = true;
      packages = [
        "com.bambulab.BambuStudio"
        "im.riot.Riot"
      ];
    };
  };
}
