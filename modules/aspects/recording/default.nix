{
  # Screen and camera recording: OBS with a virtual camera, video editing and
  # audio tools, and a Firefox profile for streaming.
  flake.modules.nixos.recording = {
    config,
    pkgs,
    ...
  }: {
    programs.obs-studio = {
      enable = true;
      enableVirtualCamera = true;

      plugins = with pkgs.obs-studio-plugins; [
        wlrobs
        obs-vaapi
        obs-pipewire-audio-capture
        obs-backgroundremoval
        obs-move-transition
        droidcam-obs
      ];
    };

    boot = {
      extraModulePackages = with config.boot.kernelPackages; [
        v4l2loopback
      ];
      kernelModules = ["v4l2loopback"];
      extraModprobeConfig = ''
        options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
      '';
    };
  };

  flake.modules.homeManager.recording = {pkgs, ...}: {
    home.packages = with pkgs; [
      droidcam
      # davinci-resolve: upstream re-uploaded the installer zip, nixpkgs hash stale
      kdePackages.kdenlive
      audacity
      kooha
      asciinema
      # ffmpeg
    ];

    programs.firefox.profiles."streaming" = {
      id = 2;
      settings = {};
      # extensions.packages = with inputs'.nur.packages.repos.rycee.firefox-addons; [
      #   kagi-search
      #   kagi-privacy-pass
      #   ublock-origin
      #   # dark-reader
      #   tree-style-tab
      # ];

      search = {
        force = true;
        default = "Kagi";
      };
    };
  };
}
