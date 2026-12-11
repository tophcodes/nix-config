{
  # Chat clients: Slack, Signal, Telegram, Discord (official and vesktop) and
  # irssi for IRC.
  flake.modules.homeManager.messengers = {
    pkgs,
    lib,
    ...
  }: {
    programs.irssi = {
      enable = true;
      networks."w3c" = {
        server.address = "irc.w3c.org";
        nick = "tophcodes";
        channels."crdt4rdf".autoJoin = true;
      };
    };

    home.packages = with pkgs; [
      slack
      signal-desktop
      telegram-desktop
      # Discord client. Electron dlopens libva.so.2 for hardware video encode,
      # which the screen share needs; neither its own closure nor the graphics
      # driver path carries the library, so the wrapper has to hand it over. The
      # driver lookup itself needs no help: nixpkgs' libva already defaults to
      # /run/opengl-driver/lib/dri. symlinkJoin rather than overrideAttrs keeps
      # this off the pnpm rebuild path, and `Exec=vesktop` resolves via PATH.
      (symlinkJoin {
        name = "vesktop-vaapi";
        paths = [vesktop];
        nativeBuildInputs = [makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/vesktop \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [libva]}
        '';
      })
      # Official client, kept alongside vesktop because vesktop's screen share is
      # broken here: its renderer patches Discord's web app, and when a patch
      # misses, the share callback hands Chromium no video stream and the capture
      # request fails. The portal and PipeWire are not involved. The official
      # client carries none of that layer. Same libva wrapper, same reason.
      (symlinkJoin {
        name = "discord-vaapi";
        paths = [discord];
        nativeBuildInputs = [makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/discord \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [libva]}
        '';
      })
      # jitsi-meet # unsafe because of possible side-channel-vuln
    ];
  };
}
