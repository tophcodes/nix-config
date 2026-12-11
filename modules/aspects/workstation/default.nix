{
  # A desktop machine's base: memory-pressure handling, Bluetooth, and the
  # GVFS and thumbnail services a file manager relies on.
  flake.modules.nixos.workstation = {
    services = {
      # Bluetooth manager
      blueman.enable = true;

      gvfs.enable = true; # Mount/trash/...
      tumbler.enable = true; # Thumbnail support in Thunar

      # Kill the worst memory hog *before* the kernel thrashes into a freeze.
      # The actual root-cause fix for the desktop lock-ups under RAM pressure:
      # zram below buys headroom, earlyoom is the safety net. Notifies the logged-in
      # graphical user (via notify-send) when it acts.
      earlyoom = {
        enable = true;
        # 12% because zram is RAM: with swap exhausted the desktop froze at ~11%
        # available, above a 5% threshold. Both limits must hold, so this only
        # fires once zram is full.
        freeMemThreshold = 12; # act when <12% RAM free
        freeSwapThreshold = 10; # ...and <10% (zram) swap free
        enableNotifications = true;
        # Killing the compositor or the terminal takes every session with it.
        extraArgs = ["--avoid" "^(Hyprland|kitty|Xwayland|systemd)$"];
      };
    };

    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };

    # Compressed RAM-backed swap. 50% of RAM of zstd-compressed swap space,
    # far faster than NVMe swap and no disk wear. It absorbs spikes without thrashing.
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };
  };
}
