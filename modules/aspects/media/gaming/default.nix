{
  # Steam with Proton-GE and Remote Play, a gamescope-nested Big Picture for
  # Remote Play, and the launchers and overlays around it.
  flake.modules.nixos.gaming = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (config.fleet.gaming) vulkanDevice;

    # Big Picture nested in gamescope, so Remote Play captures gamescope's own
    # PipeWire stream instead of the whole Hyprland output. It reuses the
    # system's Steam (same 32-bit mesa, compat tools) minus `-pipewire`: that
    # flag points Steam at the desktop portal, which inside gamescope fails
    # with "no more input formats".
    steam = config.programs.steam.package.override {extraArgs = "";};

    # Steam finds gamescope's stream by the PipeWire node name `gamescope`, and
    # PipeWire takes that name from the executable. nixpkgs wraps the binary as
    # `.gamescope-wrapped`, so Steam would fall back to the first video source
    # (the webcam). The unwrapped binary is copied under its plain name; the
    # nixpkgs wrapper only adds xprop and xwininfo to PATH, done below instead.
    gamescope = pkgs.runCommand "gamescope-plain-name" {} ''
      mkdir -p $out/bin
      cp ${pkgs.gamescope}/bin/.gamescope-wrapped $out/bin/gamescope
    '';
  in {
    options.fleet.gaming.vulkanDevice = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "1002:744c";
      description = ''
        `vendor:device` id of the GPU Steam's games render on, for a host where
        Vulkan enumerates more than one (an iGPU next to the discrete card).
        Null leaves the choice to Mesa.
      '';
    };

    config = {
      programs.steam = {
        enable = true;
        protontricks.enable = true;
        remotePlay.openFirewall = true;
        # Remote Play on Wayland captures the screen through PipeWire and the
        # portal; without this flag the client reports "Aufnahme fehlgeschlagen".
        package = pkgs.steam.override {
          extraArgs = "-pipewire";
          extraEnv = lib.optionalAttrs (vulkanDevice != null) {
            MESA_VK_DEVICE_SELECT = vulkanDevice;
          };
        };
        extraCompatPackages = with pkgs; [proton-ge-bin];
      };
      programs.gamemode.enable = true;

      environment.systemPackages = [
        # --force-grab-cursor keeps the mouse in relative mode. Without it a
        # Remote Play mouse stops at the edge of the 1920x1080 surface, which caps
        # how far a first-person camera turns.
        (pkgs.writeShellScriptBin "steam-gamescope" ''
          export PATH=${lib.makeBinPath [pkgs.xprop pkgs.xwininfo]}:$PATH
          exec ${gamescope}/bin/gamescope -W 1920 -H 1080 -w 1920 -h 1080 -r 60 -e --force-grab-cursor -- ${steam}/bin/steam -gamepadui "$@"
        '')
      ];

      services.udev.extraRules = ''
        # Thrustmaster T.Flight Rudder Pedals
        SUBSYSTEM=="input", ATTRS{idProduct}=="b679", ATTRS{idVendor}=="044f", MODE="0666", ENV{ID_INPUT_JOYSTICK}="1"
      '';
    };
  };

  flake.modules.homeManager.gaming = {pkgs, ...}: {
    home.packages = with pkgs; [
      prismlauncher # minecraft launcher
      # Epic CLI. Also the only way to fetch Fab/Marketplace content for Unreal
      # on Linux. `--include-ue` covers the Engine/Marketplace library, which
      # the Epic launcher would otherwise own and does not run here.
      legendary-gl
      protonup-qt
      opentrack

      # game manager
      (lutris.override {
        extraLibraries = pkgs:
          with pkgs; [
            libadwaita
            libunwind
            gtk4
          ];
      })

      # Console emulation, started from Steam as a non-Steam game. Each core is
      # one system: NES, SNES, GB/GBC/GBA, Master System/Mega Drive/Game Gear,
      # N64, PS1. beetle-psx-hw needs a PS1 BIOS in ~/.config/retroarch/system;
      # pcsx-rearmed runs PS1 games without one through its built-in HLE BIOS.
      (retroarch.withCores (cores:
        with cores; [
          mesen
          snes9x
          mgba
          genesis-plus-gx
          mupen64plus
          beetle-psx-hw
          pcsx-rearmed
        ]))

      gamescope
      gamemode # performance mode
      mangohud # performance overlays
      alvr

      input-remapper
    ];
  };
}
