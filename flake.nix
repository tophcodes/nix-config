{
  description = "toph's workstation: home-manager and NixOS modules for a Hyprland desktop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    # herdr-core and herdr-desktop need helpers only nixpkgs master has.
    master.url = "github:NixOS/nixpkgs/master";
    # vasa is x86_64-darwin; the release's darwin channel carries the cache
    # for that platform.
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    devkit = {
      url = "github:tophcodes/devkit";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "unstable";
    };
    luciole = {
      url = "github:noctalia-dev/luciole/v1.3.0";
      inputs.nixpkgs.follows = "unstable";
    };
    musnix.url = "github:musnix/musnix";
    tuicr.url = "github:agavra/tuicr";
    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.6.0";
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # No nixpkgs follows: upstream builds and caches only against its own
    # pinned nixpkgs-unstable, and following ours misses cache.numtide.com.
    llm-agents.url = "github:numtide/llm-agents.nix";
    # No nixpkgs follows either, so vicinae.cachix.org keeps serving the build.
    vicinae.url = "github:vicinaehq/vicinae";
    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.vicinae.follows = "vicinae";
    };
  };

  # `flakeModules.default` carries everything another flake imports. The files
  # under nix/ belong to this repository alone: its tooling and the example
  # configurations its checks evaluate.
  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} ({self, ...}: let
      default = {
        imports = [
          (inputs.import-tree ./modules/flake)
          # `config/` holds each aspect's payload: data, never modules.
          (inputs.import-tree.matchNot ".*/config/.*" ./modules/aspects)
        ];

        # Out-of-store links from these aspects resolve against this working
        # copy, whichever flake imports them.
        checkouts.${builtins.unsafeDiscardStringContext (toString self)} = "/home/toph/code/nix-config";
      };
    in {
      imports = [
        inputs.flake-parts.flakeModules.flakeModules
        inputs.flake-parts.flakeModules.modules
        default
        (inputs.import-tree ./nix)
      ];

      flake.flakeModules = {inherit default;};
    });
}
