{inputs, ...}: {
  # Zeal with its docset path and fuzzy search set, plus quick-zeal, which
  # opens it on the docsets matching the focused terminal's project.
  flake.modules.homeManager.zeal = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = "${config.xdg.configHome}/Zeal/Zeal.conf";
    docsetsDir = "${config.home.homeDirectory}/.local/share/Zeal/Zeal/docsets";
    crudini = lib.getExe pkgs.crudini;
  in {
    home.packages = [inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.quick-zeal];

    home.activation.zealConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
      run mkdir -p "$(dirname ${lib.escapeShellArg cfg})" "${docsetsDir}"
      if [ ! -f ${lib.escapeShellArg cfg} ]; then
        run touch ${lib.escapeShellArg cfg}
      fi
      run ${crudini} --set ${lib.escapeShellArg cfg} docsets path "${docsetsDir}"
      run ${crudini} --set ${lib.escapeShellArg cfg} search fuzzy_search_enabled true
    '';
  };
}
