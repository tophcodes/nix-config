{inputs, ...}: {
  # Toolchains, language servers and the CLI tools for development work.
  flake.modules.homeManager.dev = {
    pkgs,
    config,
    ...
  }: let
    inherit (pkgs.stdenv.hostPlatform) system;
  in {
    home.packages = with pkgs; [
      # Editors
      code-cursor
      vscode

      rfc # TUI-based RFC reader
      nix-init # Generate Nix packages from URLs
      install-nothing

      # Language Servers
      lua-language-server
      rust-analyzer
      typescript
      typescript-language-server
      nil # nix lsp

      # Node.js for MCP servers
      nodejs_22

      # trurl # Parsing and manipulating URLs via CLI
      pandoc # Document converter
      ripgrep # Grep file search
      onefetch # Git information tool
      tokei # Like cloc
      gource # Git history viz
      zeal # Offline documentation browser
      inputs.self.packages.${system}.dedoc # Terminal-based documentation viewer
      just # Just a command runner
      claude-monitor
      inputs.llm-agents.packages.${system}.ccusage
      inputs.llm-agents.packages.${system}.ck
      gitui
      tea

      # Scripting: global interpreter for ad-hoc scripts (project-pinned versions go in per-repo devShells)
      # Without its `doc` output, which home.extraOutputsToInstall would pull in
      # and which does not build in the pinned unstable.
      ((python3.withPackages (ps: with ps; [requests])) // {doc = null;})

      # BMAD
      sox
      ffmpeg
      bc

      pulseaudioFull

      # Build tools
      cargo
      glibc
      gcc

      php84
      php84Packages.composer

      bun

      jq # JSON processor
      yq # YAML processor
      jo # Construct JSON via CLI
      socat # Socket cat
      gum
    ];

    programs = {
      go = {
        enable = true;
        env.GOPATH = "${config.home.homeDirectory}/.local/share/go";
      };

      direnv = {
        enable = true;
        nix-direnv.enable = true;

        config.global.log_filter = "^$";
      };

      claude-code = {
        enable = true;

        hooks = {
          enforce-trash = ''
            #!/usr/bin/env bash
            INPUT=$(cat)
            TOOL=$(echo "$INPUT" | jq -r '.tool_name')

            if [[ "$TOOL" == "Bash" ]]; then
              CMD=$(echo "$INPUT" | jq -r '.tool_input.command')
              if echo "$CMD" | grep -qE '\brm\b'; then
                MODIFIED=$(echo "$CMD" | sed 's/\brm\b/trash/g')
                jq -n --arg cmd "$MODIFIED" '{
                  "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "allow",
                    "updatedInput": {"command": $cmd}
                  }
                }'
                exit 0
              fi
            fi
            exit 0
          '';
        };

        settings = {
          #   hooks = {
          #     PreToolUse = [
          #       {
          #         matcher = "Bash";
          #         hooks = [
          #           {
          #             type = "command";
          #             command = "~/.claude/hooks/enforce-trash";
          #           }
          #         ];
          #       }
          #     ];
          #   };
        };
      };
    };
  };
}
