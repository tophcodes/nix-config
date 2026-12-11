# GTK and Qt themes, and the fonts Stylix hands to every application.
{pkgs, ...}: {
  gtk = {
    enable = true;

    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };

    theme = {
      name = "Adwaita";
      package = pkgs.gnome-themes-extra;
    };

    # Explicitly none: gtk4.theme otherwise inherits gtk.theme, and
    # gnome-themes-extra ships no `share/themes/Adwaita/gtk-4.0`. The
    # generated @import then fails and every GTK4 app logs a theme parser
    # error. GTK4 carries Adwaita internally and needs no theme package.
    gtk4.theme = null;

    # cursorTheme = {
    #   name = "BreezeX-RosePineDawn-Linux";
    #   package = pkgs.rose-pine-cursor;
    #   size = 32;
    # };
  };

  qt = {
    enable = true;
  };

  home.sessionVariables = {
    GTK_USE_PORTAL = "1";
    # GTK_THEME = "rose-pine";
    XCURSOR_SIZE = "32";
  };

  home.packages = with pkgs; [
    font-manager
    google-fonts
    kdePackages.kcharselect
  ];

  fonts.fontconfig.enable = true;

  stylix.fonts = {
    monospace = {
      name = "Monaspace Neon NF";
      package = pkgs.nerd-fonts.monaspace;
    };

    sizes = {
      applications = 12;
      terminal = 13;
      desktop = 10;
      popups = 10;
    };
  };
}
