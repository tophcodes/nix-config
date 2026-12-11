{inputs, ...}: {
  # The vicinae launcher with its extensions. The NixOS half adds the binary
  # cache the prebuilt vicinae comes from.
  flake.modules.nixos.vicinae = {
    nixpkgs.overlays = [inputs.vicinae.overlays.default];

    nix.settings = {
      extra-substituters = ["https://vicinae.cachix.org"];
      extra-trusted-public-keys = [
        "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
      ];
    };
  };

  flake.modules.homeManager.vicinae = {pkgs, ...}: let
    exts = inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [inputs.vicinae.homeManagerModules.default];

    services.vicinae = {
      enable = true;
      systemd = {
        enable = true;
        autoStart = true;
        environment.USE_LAYER_SHELL = 1;
      };

      # Settings snapshot. To refresh after tweaking via the vicinae GUI:
      #   cat ~/.config/vicinae/settings.json  # strip leading // comments
      #   -> overwrite ./config/settings.json and `just switch hm`.
      settings = builtins.fromJSON (builtins.readFile ./config/settings.json);

      extensions = [
        exts.nix
        exts.github
        exts.protondb-search
        exts.process-manager
        # NOTE: `dbus` is excluded by upstream `vicinae-extensions` because its
        # node-gyp build currently fails (see flake.nix in vicinaehq/extensions,
        # `removeAttrs [ "dbus" "systemd" ]`). Until that's resolved, install
        # the DBus extension imperatively via the vicinae extension store.
      ];
    };
  };
}
