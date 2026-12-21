# yk-relay runs on vasa, an x86_64-darwin Mac outside `systems`, so it gets a
# single output for that platform instead of a whole perSystem.
{inputs, ...}: {
  flake.packages.x86_64-darwin.yk-relay =
    inputs.nixpkgs-darwin.legacyPackages.x86_64-darwin.callPackage ../packages/yk-relay/package.nix {};
}
