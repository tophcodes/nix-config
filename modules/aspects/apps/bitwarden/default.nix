{
  # Bitwarden desktop client and CLI. The server URL is set in the client.
  flake.modules.homeManager.bitwarden = {pkgs, ...}: {
    home.packages = with pkgs; [
      bitwarden-desktop
      bitwarden-cli
    ];
  };
}
