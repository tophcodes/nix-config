{pkgs, ...}: {
  programs.fastfetch = let
    ansiLogo = pkgs.fetchFromGitHub {
      owner = "4DBug";
      repo = "nix-ansi";
      rev = "3be6d1d";
      sha256 = "sha256-QmoyLTDZu7gmkmU25FX6eNZfqqdYoqPaWGJnsSC+kg4=";
    };
  in {
    enable = true;
    settings = {
      logo = {
        type = "file";
        source = "${ansiLogo}/nix.txt";
      };

      display.separator = " → ";

      modules = [
        {
          type = "title";
          key = "";
        }

        "break"
        {
          type = "os";
          key = "os";
          format = "{2}";
        }
        {
          type = "kernel";
          key = "";
        }
        {
          type = "packages";
          key = "";
        }

        "break"
        {
          type = "wm";
          key = "";
        }
        {
          type = "terminal";
          key = "";
        }
        {
          type = "shell";
          key = "";
        }

        "break"
        {
          type = "cpu";
          key = "";
        }
        {
          type = "gpu";
          key = "";
        }
        {
          type = "memory";
          key = "";
        }

        "break"
        {
          type = "disk";
          key = "";
          # format = "{mountpoint}";
        }
        {
          type = "swap";
          key = "";
        }

        "break"
        {
          type = "monitor";
          key = "";
        }
        {
          type = "keyboard";
          key = "";
        }
      ];
    };
  };
}
