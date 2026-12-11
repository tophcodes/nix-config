{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "effectcraft";
  version = "0.25.1";
  # nixpkgs has no effectcraft, and the upstream flake does not evaluate: its
  # flake.nix has CRLF line endings, which Nix rejects. The release AppImage is
  # the remaining source.
  src = fetchurl {
    url = "https://github.com/storytold/effectcraft/releases/download/v${version}/effectcraft-${version}-linux-x86_64.AppImage";
    hash = "sha256-faFPXKggJ+LLcJ3JGAbHDOQf9DKt8n0tCjeInSG3obo=";
  };
  contents = appimageTools.extractType2 {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -Dm444 ${contents}/*.desktop -t $out/share/applications
      cp -r ${contents}/usr/share/icons $out/share/
    '';

    meta = {
      description = "Motion graphics and compositing tool";
      homepage = "https://github.com/storytold/effectcraft";
      license = with lib.licenses; [asl20 mit];
      mainProgram = "effectcraft";
      platforms = ["x86_64-linux"];
    };
  }
