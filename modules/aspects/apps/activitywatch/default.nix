{inputs, ...}: {
  # ActivityWatch on Wayland: the server, awatcher for windows and AFK, and a
  # watcher for the programs running inside terminal emulators.
  flake.modules.homeManager.activitywatch = {pkgs, ...}: {
    services.activitywatch = {
      enable = true;
      # Stock aw-watcher-window/afk are X11-only. awatcher (declared
      # separately via systemd.user.services) replaces both on Wayland.
      watchers = {};
    };

    systemd.user.services.awatcher = {
      Unit = {
        Description = "ActivityWatch awatcher (Wayland window + AFK)";
        # Needs the Wayland compositor, so bind to graphical-session, not
        # activitywatch.target (which starts at default.target, pre-Wayland).
        After = ["activitywatch.service" "graphical-session.target"];
        Wants = ["activitywatch.service"];
        PartOf = ["graphical-session.target"];
        # Wayland socket can lag behind session start; let it retry freely.
        StartLimitIntervalSec = 0;
      };

      Service = {
        ExecStart = "${pkgs.awatcher}/bin/awatcher";
        Restart = "always";
        RestartSec = "5s";
      };

      Install.WantedBy = ["graphical-session.target"];
    };

    systemd.user.services.aw-watcher-terminal = {
      Unit = {
        Description = "ActivityWatch watcher: programs inside terminal emulators";
        # Bind to graphical-session, not activitywatch.target (which starts at
        # default.target, before the session is up).
        After = ["activitywatch.service" "graphical-session.target"];
        Wants = ["activitywatch.service"];
        PartOf = ["graphical-session.target"];
        StartLimitIntervalSec = 0;
      };

      Service = {
        ExecStart = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.aw-watcher-terminal}/bin/aw-watcher-terminal";
        Restart = "on-failure";
        RestartSec = "5s";
      };

      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
