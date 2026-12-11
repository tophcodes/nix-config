{
  # gnome-keyring as the Secret Service, unlocked at login and re-keyed when
  # the account password changes.
  flake.modules.nixos.keyring = {
    services.gnome.gnome-keyring.enable = true;

    # Re-key the gnome-keyring login keyring when the account password
    # changes. Without this the keyring keeps the old password and every
    # Secret Service client prompts for a password that no longer exists.
    security.pam.services.passwd.enableGnomeKeyring = true;
  };

  flake.modules.homeManager.keyring = {
    lib,
    pkgs,
    ...
  }: {
    # gnome-keyring reads the name of the default collection from this file and
    # appends ".keyring" to find it. gkr-pam only ever unlocks the collection
    # named "login". Pointing the default at anything else leaves it locked, and
    # every Secret Service client (Chromium, Zed, GVFS, xdg-portal) raises a
    # password prompt on first access.
    #
    # Written as a plain file, deliberately not a store symlink: gnome-keyring
    # rewrites it whenever the default collection changes, which a read-only
    # symlink into /nix/store would break.
    home.activation.keyringDefault = lib.hm.dag.entryAfter ["writeBoundary"] ''
      dir="$HOME/.local/share/keyrings"
      if [ "$(cat "$dir/default" 2>/dev/null)" != "login" ]; then
        run mkdir -p -m700 "$dir"
        run install -m600 ${pkgs.writeText "keyring-default" "login"} "$dir/default"
      fi
    '';
  };
}
