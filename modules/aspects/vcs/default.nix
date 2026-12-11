{
  # Git and jj with one identity, both signing with the same GPG key.
  flake.modules.homeManager.vcs = {pkgs, ...}: {
    home.packages = with pkgs; [
      git
      gh
      git-absorb
      delta # Diffing tool
      onefetch # neofetch for git repos
    ];

    programs.git = {
      enable = true;

      signing = {
        signByDefault = true;
        key = "925AC7D69955293F";
      };

      settings = {
        user = {
          name = "Christopher Mühl";
          email = "toki@toph.so";
        };
        push = {
          default = "current";
          autoSetupRemote = true;
          followTags = true;
        };
        pull.ff = "only";
        column.ui = "auto"; # Display columns in `git branch` automatically
        branch.sort = "-committerdate"; # Sort `git branch` by last commit date
        rerere.enabled = true; # Enable reuse recorded resolution, for automatic merge resolution
        alias.force-push = "push --force-with-lease"; # Safe force pushes
        fetch.writeCommitGraph = true; # Automatically write the commit graph on fetches
        init.defaultBranch = "main";
        # core.pager = "delta";
        # interactive.diffFilter = "delta --color-only";
        delta = {
          navigate = true;
          dark = true;
        };
        merge.conflictstyle = "zdiff3";
      };
    };

    programs.jujutsu = {
      enable = true;
      settings = {
        user = {
          name = "Christopher Mühl";
          email = "toki@toph.so";
        };
        # Repos here carry generated artefacts (screenshots, exports) well above
        # the 1MiB default, and jj snapshots the working copy without staging.
        snapshot.max-new-file-size = "5MiB";
        # Sign at push time: signing on every snapshot would call gpg on
        # nearly every jj command.
        signing = {
          behavior = "drop";
          backend = "gpg";
          key = "925AC7D69955293F";
        };
        git.sign-on-push = true;
      };
    };
  };
}
