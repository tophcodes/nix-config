{pkgs, ...}:
pkgs.writeShellApplication {
  name = "active-window";
  runtimeInputs = [pkgs.jq];
  text = ''
    if [[ -n "''${NIRI_SOCKET:-}" ]]; then
      niri msg --json focused-window \
        | jq '{compositor: "niri", class: .app_id, pid: .pid, title: .title}'
    elif [[ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
      hyprctl activewindow -j \
        | jq '{compositor: "hyprland", class: .class, pid: .pid, title: .title}'
    else
      printf '{"compositor":"unknown","class":null,"pid":null,"title":null}\n'
    fi
  '';
}
