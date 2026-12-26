{inputs, ...}: {
  # Desktop applications and the default handlers for files opened from a
  # file manager or a link.
  flake.modules.homeManager.apps = {
    pkgs,
    config,
    ...
  }: let
    defaultApplicationPackages = with pkgs; [
      # Earlier entries win for a type several packages handle.
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default # file manager; not in the pinned unstable yet
      nautilus # fallback for archive types luciole does not open
      loupe # image viewer
      pdfcraft # pdf viewer
      # kdePackages.ark # Archives
      vlc # Video player
      marktext # markdown editor/viewer
    ];
    onedriveMount = "${config.home.homeDirectory}/OneDrive";
  in {
    xdg.mimeApps = {
      enable = true;

      inherit defaultApplicationPackages;

      defaultApplications = {
        "text/markdown" = "marktext.desktop";
        "text/x-markdown" = "marktext.desktop";
        "application/pdf" = "ai.storyteller.pdfcraft.desktop";
      };
    };

    # onedriver sets up its own systemd service.
    programs.onedrive = {
      enable = true;
      # settings = {
      #   skip_dir = "Dokumente|Backup";
      #   skip_dir_strict_match = "true";
      # };
    };

    home.file."Dokumente".source = config.lib.file.mkOutOfStoreSymlink "${onedriveMount}/_EchteDokumente";

    home.packages = with pkgs;
      [
        unzip
        dua # Interactively view disk space usage
        numbat # Scientific calculations
        croc # File transfer
        solaar # Logitech mouse driver
        bottom # System resource monitor
        grim # Screenshots
        slurp # Region selection
        gradia # Screenshot annotation/editing
        portfolio # Investment management

        tabiew # csv viewer
        trashy # Freedesktop trash management (Rust)

        # Productivity
        obsidian # Note taking
        thunderbird # Email client
        wordcraft # word processor
        gridcraft # spreadsheets
        qalculate-gtk # GUI calculator app
        (speedcrunch.overrideAttrs (_final: _prev: {
          version = "1.1.0";
          src = fetchFromGitHub {
            owner = "heldercorreia";
            repo = "speedcrunch";
            tag = "v1.1.0";
            hash = "sha256-ynDmrdokW9Lvbd+wmwtFxyUP11W0GGV+3l8UMNq+TrU=";
          };
          # Qt 6 support is upstream from 1.1 on.
          patches = [];
        })) # High-precision calculator; nixpkgs still ships 0.12
        calibre # eBook Manager

        # loupe # Photo viewer

        (dokieli.overrideAttrs
          (_final: _prev: {
            installPhase = ''
              runHook preInstall
              mkdir -p $out/bin
              cp -r * $out
              rm $out/LICENSE
              runHook postInstall
            '';
          }))
        cider-2 # Apple music player

        filezilla # FTP Client
        mochi # SRS flashcards
        stellarium # Planetarium

        wakatime-cli
      ]
      ++ defaultApplicationPackages;
  };
}
