{inputs, ...}: {
  # Image, video, audio and 3D tools: the storytold Craft suite, game engines,
  # CAD, modular synthesis and the slicer for the 3D printer.
  flake.modules.homeManager.creativity = {pkgs, ...}: let
    inherit (pkgs.stdenv.hostPlatform) system;
    # `.uproject` has no registered media type, so a file manager has nothing to
    # associate the editor with until one is declared. The files are JSON, hence
    # the subclass.
    uproject-mime = pkgs.writeTextDir "share/mime/packages/unreal-project.xml" ''
      <?xml version="1.0" encoding="UTF-8"?>
      <mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
        <mime-type type="application/x-uproject">
          <comment>Unreal Engine project</comment>
          <sub-class-of type="application/json"/>
          <glob pattern="*.uproject"/>
        </mime-type>
      </mime-info>
    '';
  in {
    home.packages = with pkgs; [
      #inputs.affinity-nix.packages.${system}.v3 # adobe suite replacement
      # storytold Craft suite
      photocraft
      lightcraft
      inputs.master.legacyPackages.${system}.filmcraft # not in the pinned unstable yet
      inputs.self.packages.${system}.effectcraft
      soundcraft
      # rawtherapee

      godot
      # Environment only: the engine tree itself is user-supplied, see the
      # package for where it is expected.
      inputs.self.packages.${system}.unreal-engine
      uproject-mime
      aseprite # Yes I have a license

      # CAD
      # From master for the newer releases; both are in the binary cache there.
      inputs.master.legacyPackages.${system}.freecad
      inputs.master.legacyPackages.${system}.blender
      inputs.self.packages.${system}.solidcraft
      openscad
      antimony

      vcv-rack # eurorack synth simulator
      supercollider # audio programming language

      # The printer sits in another VLAN, where SSDP discovery cannot reach it and
      # Bambu Studio's network plugin then talks to the wrong port. Orca's manual
      # printer setup bypasses that plugin.
      orca-slicer
    ];

    xdg.desktopEntries.unreal-engine = {
      name = "Unreal Editor";
      genericName = "Game Engine";
      # %f, not %U: the editor takes a filesystem path to the .uproject, and
      # rejects the file:// URI a file manager hands to %U.
      exec = "unreal-engine %f";
      terminal = false;
      type = "Application";
      mimeType = ["application/x-uproject"];
      categories = ["Development" "IDE"];
    };

    xdg.mimeApps.defaultApplications."application/x-uproject" = "unreal-engine.desktop";
  };
}
