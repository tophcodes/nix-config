{pkgs, ...}: let
  # Each profile gets its own `--name` (Wayland app_id / X11 WM_CLASS), so
  # Hyprland windowrules can pin each profile's windows to a workspace
  # (see the hyprland aspect's window rules).
  profiles = ["default" "work" "prune"];
in
  pkgs.stdenv.mkDerivation {
    name = "firefox-profiles";
    pname = "firefox-profiles";

    dontUnpack = true;
    nativeBuildInputs = [pkgs.copyDesktopItems];

    desktopItems =
      map (
        profile:
          pkgs.makeDesktopItem {
            name = "firefox-${profile}";
            desktopName = "Firefox (${profile})";
            comment = "Firefox with the '${profile}' profile";
            exec = "firefox -P ${profile} --name firefox-${profile} %u";
            icon = "firefox";
            categories = ["Network" "WebBrowser"];
          }
      )
      profiles;

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      runHook postInstall
    '';
  }
