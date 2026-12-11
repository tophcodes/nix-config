{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "solidcraft";
  version = "0.61.0";
  # nixpkgs has no solidcraft. The upstream flake builds from source, a large
  # Rust build on every update; the release AppImage is the prebuilt form.
  src = fetchurl {
    url = "https://github.com/tangency-labs/solidcraft/releases/download/v${version}/solidcraft-${version}-linux-x86_64.AppImage";
    hash = "sha256-XWQDNkbtv5SizuRs1emmjgav0ykB0crFp05lxGIrBLI=";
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
      description = "Parametric 3D CAD application";
      homepage = "https://github.com/tangency-labs/solidcraft";
      license = with lib.licenses; [asl20 mit];
      mainProgram = "solidcraft";
      platforms = ["x86_64-linux"];
    };
  }
