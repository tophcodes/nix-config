{pkgs, ...}:
pkgs.writeShellApplication {
  name = "yk-relay";
  # ssh and sudo come from the Mac itself: its ssh holds the keychain agent.
  # The USB/IP server is a build of a patched usbip fork outside this flake,
  # found through YK_RELAY_SERVER.
  runtimeInputs = [
    pkgs.age-plugin-yubikey
    pkgs.coreutils
    pkgs.fzf
    pkgs.gawk
    pkgs.gnused
    pkgs.netcat
    pkgs.yubikey-manager
  ];
  text = builtins.readFile ./yk-relay.sh;
}
