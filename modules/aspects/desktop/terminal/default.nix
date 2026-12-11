{inputs, ...}: {
  # Shells, prompt, aliases and the CLI tools every home gets.
  flake.modules.homeManager.terminal = {pkgs, ...}: {
    imports = [./_home];

    # The prompt's jj fields come from devkit's jj-where, which
    # claude-statusline renders as well.
    home.packages = [inputs.devkit.packages.${pkgs.stdenv.hostPlatform.system}.jj-where];
  };
}
