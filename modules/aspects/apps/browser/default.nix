{inputs, ...}: {
  # Firefox with one profile per context, and the URL handler that picks the
  # profile from where a link was clicked. The add-ons come from NUR, so the
  # package set needs `pkgs.nur` (NUR's overlay).
  flake.modules.homeManager.browser = {pkgs, ...}: let
    packages = inputs.self.packages.${pkgs.stdenv.hostPlatform.system};
  in {
    home.packages = [
      packages.firefox-with-context # Open URLs in different browser profiles based on context
      packages.firefox-profiles # Launcher entries per profile (default/work/prune), each with its own window class
    ];

    xdg.mimeApps.defaultApplications = {
      "text/html" = "firefox-with-context.desktop";
      "x-scheme-handler/http" = "firefox-with-context.desktop";
      "x-scheme-handler/https" = "firefox-with-context.desktop";
    };

    programs.firefox = {
      enable = true;
      configPath = ".mozilla/firefox";

      profiles = {
        "default" = {
          id = 0;
          extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
            tridactyl
          ];
        };
        "work" = {
          id = 1;
          extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
            tridactyl
          ];
        };
        "prune".id = 3;
      };
    };

    # Tridactyl config
    home.file.".config/tridactyl/tridactylrc".text = ''
      " Tridactyl config for keyboard-driven browsing

      " Use hjkl for scrolling
      bind j scrollline 10
      bind k scrollline -10
      bind h scrollpx -50
      bind l scrollpx 50

      " Use J/K for tab navigation
      bind J tabnext
      bind K tabprev

      " Use d/u for half-page scrolling
      bind d scrollpage 0.5
      bind u scrollpage -0.5

      " Use gg/G for top/bottom
      bind gg scrollto 0
      bind G scrollto 100

      " Use f for link hints (already default)
      bind f hint
      bind F hint -b

      " Use x to close tab
      bind x tabclose

      " Use X to restore closed tab
      bind X undo

      " Use o/O for open/open in new tab
      bind o fillcmdline open
      bind O fillcmdline tabopen

      " Use / for search
      bind / fillcmdline find
      bind n findnext
      bind N findnext -1

      " Use r to reload
      bind r reload

      " Use H/L for back/forward
      bind H back
      bind L forward

      " Disable search engine fallback
      set searchengine duckduckgo

      " Editor integration (opens in helix)
      set editorcmd kitty hx
    '';

    # profile-sync-daemon stays off: on NVMe the tmpfs profile buys little, and
    # it kept a full on-disk copy of every profile plus one full
    # crash-recovery copy per unclean shutdown on the root disk (31 GB for a
    # 3 GB profile, its BACKUP_LIMIT notwithstanding).
    services.psd.enable = false;
  };
}
