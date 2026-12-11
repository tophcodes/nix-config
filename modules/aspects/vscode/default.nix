{inputs, ...}: {
  # VS Code themes that follow the light/dark switch: Dracula dark, Stylix light.
  # Needs the stylix aspect for config.lib.stylix.
  flake.modules.homeManager.vscode = {
    pkgs,
    config,
    lib,
    ...
  }: let
    inherit (config.lib.stylix) colors;
    stylixExt =
      pkgs.runCommandLocal "stylix-vscode" {
        theme = builtins.toJSON (import "${inputs.stylix}/modules/vscode/templates/theme.nix" colors);
        passAsFile = ["theme"];
      } ''
        mkdir -p "$out/themes"
        ln -s ${inputs.stylix}/modules/vscode/package.json "$out/package.json"
        cp "$themePath" "$out/themes/stylix.json"
      '';
    draculaExt = pkgs.vscode-extensions.dracula-theme.theme-dracula;
  in {
    # Dracula has no free Alucard for VS Code, so the light half is the theme
    # Stylix renders from its scheme, which is Alucard. It keeps the label
    # "Stylix" from the package.json it links.
    home.file = {
      ".vscode/extensions/stylix.stylix".source = stylixExt;
      ".vscode/extensions/dracula-theme.theme-dracula".source = "${draculaExt}/share/vscode/extensions/dracula-theme.theme-dracula";
    };

    # VS Code writes its settings as JSONC, and a hand-edited file usually grows
    # comments. jq cannot read those, and no CLI writes them back, so a file with
    # comments is left to its owner rather than rewritten without them.
    home.activation.vscodeTheme = lib.hm.dag.entryAfter ["writeBoundary"] ''
      settings="$HOME/.config/Code/User/settings.json"
      if [ -f "$settings" ] && ! [ -L "$settings" ]; then
        if ${pkgs.jq}/bin/jq -e . "$settings" >/dev/null 2>&1; then
          tmp=$(mktemp)
          ${pkgs.jq}/bin/jq '
            ."window.autoDetectColorScheme" = true
            | ."workbench.preferredLightColorTheme" = "Stylix"
            | ."workbench.preferredDarkColorTheme" = "Dracula Theme"
          ' "$settings" > "$tmp" \
            && mv "$tmp" "$settings"
        else
          echo "vscodeTheme: $settings is not plain JSON, leaving the theme alone"
        fi
      fi
    '';
  };
}
