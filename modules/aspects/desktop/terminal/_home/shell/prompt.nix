{config, ...}: let
  unicode = code: builtins.fromJSON ''"${code}" '';
in {
  # oh-my-posh calls set_poshcontext before every render, and its init defines
  # an empty one. This definition has to load after that init, which
  # interactiveShellInit does; an autoloaded function file would never load
  # because the name is already taken.
  programs.fish.interactiveShellInit = builtins.readFile ./set_poshcontext.fish;

  programs.oh-my-posh = {
    enable = true;
    enableNushellIntegration = config.programs.nushell.enable;
    enableFishIntegration = config.programs.fish.enable;

    settings = {
      "$schema" = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json";
      version = 3;
      final_space = true;

      palette = {
        os = "#acb0be";
        closer = "p:blue";
        pink = "#f4b8e4";
        lavender = "#babbf1";
        blue = "#8caaee";
        red = "#e78284";
        surface = "#414559";
      };

      blocks = [
        {
          alignment = "left";
          type = "prompt";
          newline = true;
          segments = [
            # Inside a jj repository the path reads <repo>/<subdir>, with the
            # repository named after the main checkout even from a secondary
            # workspace (POSH_REPO_PATH, set by set_poshcontext). Elsewhere it
            # is the full path.
            {
              foreground = "p:pink";
              style = "plain";
              template = "{{ if .Env.POSH_REPO_PATH }}{{ .Env.POSH_REPO_PATH }}{{ else }}{{ .Path }}{{ end }} ";
              type = "path";
              properties = {
                home_icon = "~";
                style = "full";
              };
            }
            {
              foreground = "p:os";
              style = "plain";
              template = ''{{ if .Env.IN_NIX_SHELL }}󱄅{{ $name := trimSuffix "-env" .Env.name }}{{ if and (ne $name "default") (ne $name .Env.POSH_REPO) }} {{ $name }}{{ end }} {{ end }}'';
              type = "text";
            }
            # In a colocated repo git HEAD is permanently detached: jj points it at
            # the parent of the working-copy commit, because that commit is
            # rewritten on every file change and no branch can follow it. The git
            # segment would read "detached at <sha>" forever, so it stands down
            # (`disable_with_jj` below) and this one answers instead, from
            # devkit's jj-where through set_poshcontext. A muster session puts
            # its own bookmark under every workspace, so the nearest bookmark
            # names the session.
            {
              foreground = "p:lavender";
              template = "{{ if .Env.POSH_JJ_BOOKMARK }}<b>{{ .Env.POSH_JJ_BOOKMARK }}</b>{{ if ne .Env.POSH_JJ_AHEAD \"0\" }}<p:blue>+{{ .Env.POSH_JJ_AHEAD }}</>{{ end }}{{ if .Env.POSH_JJ_REMOTE }} {{ .Env.POSH_JJ_REMOTE }}{{ end }} {{ end }}{{ if .Env.POSH_JJ_CHANGES }}({{ .Env.POSH_JJ_CHANGES }}) {{ end }}{{ if .Env.POSH_JJ_PARENT }}<d>{{ truncE 40 .Env.POSH_JJ_PARENT }}</d> {{ end }}";
              style = "plain";
              type = "text";
              min_width = 70;
            }
            {
              foreground = "p:lavender";
              template = "{{ .HEAD }}{{ if .Working.Changed }} *{{ end }}{{ if .Staging.Changed }} +{{ end }}{{ if gt .Ahead 0 }} {{ end }}{{ if gt .Behind 0 }} {{ end }} ";
              style = "plain";
              type = "git";
              min_width = 70;
              properties = {
                disable_with_jj = true;
                branch_icon = unicode "\\ue725 ";
                cherry_pick_icon = unicode "\\ue29b ";
                commit_icon = unicode "\\uf417 ";
                merge_icon = unicode "\\ue727 ";
                no_commits_icon = unicode "\\uef0c3 ";
                rebase_icon = unicode "\\ue728 ";
                revert_icon = unicode "\\uf0e2 ";
                tag_icon = unicode "\\uf412 ";
                fetch_status = true;
                fetch_upstream_icon = false;
              };
            }
          ];
        }
        {
          alignment = "left";
          type = "prompt";
          newline = true;
          segments = [
            {
              foreground = "p:pink";
              style = "plain";
              template = "{{ .FormattedMs }} ";
              type = "executiontime";
              properties = {
                style = "austin";
                threshold = 1000;
              };
            }
            {
              foreground = "p:red";
              background = "p:surface";
              style = "plain";
              template = unicode "{{ if .Error }}\\uf06d {{ .String }} {{ end }}";
              type = "status";
              properties = {
                always_enabled = true;
              };
            }
            {
              foreground = "p:closer";
              template = "λ";
              style = "plain";
              type = "text";
            }
          ];
        }
      ];
    };
  };
}
