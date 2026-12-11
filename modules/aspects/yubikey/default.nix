{
  # The YubiKey for GPG signing, age (agenix rekey), FIDO2 and U2F login,
  # including a key attached over USB/IP from another machine. The host
  # supplies the U2F key mapping as /etc/u2f-mappings.
  #
  # Needs the `user` aspect for `fleet.user`.
  flake.modules.nixos.yubikey = {
    config,
    lib,
    pkgs,
    ...
  }: let
    user = config.fleet.user.name;
  in {
    # Smartcard support, necessary for Yubikey logins
    services.pcscd.enable = true;

    programs.gnupg.agent = {
      enable = true;
      pinentryPackage = pkgs.pinentry-gtk2;
      enableSSHSupport = true;
    };

    # Yubikey U2F/FIDO2 login. control defaults to "sufficient" → touch the key
    # OR type the password. Covers every PAM service (sddm, login/noctalia-lock,
    # sudo).
    security.pam.u2f = {
      enable = true;
      settings = {
        cue = true; # show "touch your security key" prompt
        authfile = "/etc/u2f-mappings";
      };
    };

    # Password-primary, key optional: move the u2f rule *after* pam_unix so a
    # correct password short-circuits (sufficient) before u2f ever polls the key.
    # Wrong/empty password falls through to u2f → touch to log in. Without this
    # reorder u2f runs first and blocks on a touch every time the key is plugged.
    #
    # "hyprlock" is in this list for two reasons: it reorders u2f *and* materializes
    # the `hyprlock` PAM service (→ /etc/pam.d/hyprlock). The hypridle lock uses
    # hyprlock, which authenticates against this service. Without it, unlock
    # can't verify the password and you'd be locked out.
    #
    # sddm is absent on purpose: its auth stack is a substack of "login", so it
    # inherits the order set there and has no pam_unix rule of its own.
    security.pam.services = lib.genAttrs ["login" "sudo" "hyprlock"] (svc: {
      rules.auth.u2f.order =
        lib.mkForce (config.security.pam.services.${svc}.rules.auth.unix.order + 10);
    });

    # pcscd asks polkit for every client, and the default rule admits only an
    # active local session. The YubiKey reaches this host over the USB/IP relay
    # from vasa while every session of the user is remote, so the user gets the
    # card from any session. The key's PIN and touch policy still guard its
    # private keys.
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if ((action.id == "org.debian.pcsc-lite.access_pcsc" ||
             action.id == "org.debian.pcsc-lite.access_card") &&
            subject.user == "${user}") {
          return polkit.Result.YES;
        }
      });
    '';

    services.udev.extraRules = ''
      # FIDO tokens attached over USB/IP (the YubiKey on vasa) belong to group fido.
      # uaccess grants only the active seat0 session, which is the SDDM
      # greeter whenever no Hyprland session runs.
      SUBSYSTEM=="hidraw", DEVPATH=="*/vhci_hcd.*", ENV{ID_FIDO_TOKEN}=="1", GROUP="fido", MODE="0660"
    '';
    users.groups.fido.members = [user];

    # vhci-hcd attaches USB devices exported over USB/IP, e.g. the YubiKey
    # plugged into vasa, tunnelled through SSH.
    boot.kernelModules = ["vhci-hcd"];
    environment.systemPackages = [config.boot.kernelPackages.usbip];
  };

  flake.modules.homeManager.yubikey = {pkgs, ...}: let
    # The `pinentry` on PATH, which rage (agenix rekey) asks for the YubiKey PIN.
    # pinentry-qt from nixpkgs has no curses fallback and exits silently without
    # a display, and rage passes no tty name, so an SSH session gets the curses
    # variant pointed at the controlling terminal.
    pinentry = pkgs.writeShellApplication {
      name = "pinentry";
      text = ''
        if [ -n "''${WAYLAND_DISPLAY:-}" ] || [ -n "''${DISPLAY:-}" ]; then
          exec ${pkgs.pinentry-qt}/bin/pinentry-qt "$@"
        fi
        exec ${pkgs.pinentry-curses}/bin/pinentry-curses --ttyname /dev/tty "$@"
      '';
    };
  in {
    home.packages = [
      pinentry
      pkgs.gnupg
      pkgs.yubikey-manager
    ];

    programs.gpg.enable = true;

    # Route scdaemon through pcscd instead of its own exclusive CCID driver, so it
    # coexists with age-plugin-yubikey (also via pcscd) on the YubiKey's single
    # CCID interface. Without this the two fight for the card and `agenix rekey`
    # intermittently reports the YubiKey as "not connected". Needs services.pcscd
    # from the NixOS half of this aspect.
    programs.gpg.scdaemonSettings.disable-ccid = true;

    services.gpg-agent = {
      enable = true;
      pinentry.package = pkgs.pinentry-qt;
    };

    # home.file.".gnupg/gpg-agent.conf".text = ''
    #   pinentry-program /run/current-system/sw/bin/pinentry
    # '';
  };
}
