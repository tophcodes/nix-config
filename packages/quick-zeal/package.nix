{
  pkgs,
  active-window,
}:
pkgs.writeShellApplication {
  name = "quick-zeal";
  runtimeInputs = [active-window pkgs.jq];
  text = builtins.readFile ./quick-zeal.sh;
}
