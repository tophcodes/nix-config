{
  # 1Password with its CLI and system-authentication integration.
  #
  # Needs the `user` aspect for `fleet.user`.
  flake.modules.nixos."1password" = {config, ...}: {
    programs = {
      _1password.enable = true;
      _1password-gui = {
        enable = true;
        # Certain features, including CLI integration and system authentication support,
        # require enabling PolKit integration on some desktop environments (e.g. Plasma).
        polkitPolicyOwners = [config.fleet.user.name];
      };
    };
  };
}
