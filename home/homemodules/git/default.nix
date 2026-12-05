{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) git color;
in {
  options.homemodules.git = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf git.enable {
    programs.difftastic = {
      enable = true;
      git = {
        enable = true;
        # Uses difftastic for `git diff` and `git difftool`; pass `--no-ext-diff`
        # (or use `git add -p`) to fall back to diff-so-fancy.
        mode = "both";
      };
      options = {
        background =
          if color.isDark
          then "dark"
          else "light";
      };
    };

    # Keep diff-so-fancy installed for interactive.diffFilter (`git add -p`),
    # while letting difftastic own `git diff` / `git difftool`.
    programs.diff-so-fancy = {
      enable = true;
      enableGitIntegration = false;

      settings = {
        changeHunkIndicators = true;
        markEmptyLines = false;
        stripLeadingSymbols = true;
      };
    };

    programs.git = {
      enable = true;

      # settings.user.email = "christoph.urlacher@protonmail.com";
      # settings.user.name = "Christoph Urlacher";

      settings = {
        user = {
          email = git.userEmail;
          name = git.userName;
        };

        core = {
          compression = 9;
          # whitespace = "error";
          preloadindex = true;
        };

        init = {
          defaultBranch = "main";
        };

        gpg = {
          ssh = {
            allowedSignersFile = "~/.ssh/allowed_signers";
          };
        };

        status = {
          branch = true;
          showStash = true;
          showUntrackedFiles = "all";
        };

        pull = {
          default = "current";
          rebase = true;
        };

        push = {
          autoSetupRemote = true;
          default = "current";
          followTags = true;
        };

        rebase = {
          autoStash = true;
          missingCommitsCheck = "warn";
        };

        diff = {
          context = 3;
          renames = "copies";
          interHunkContext = 10;
        };

        difftool = {
          prompt = false;
        };

        pager = {
          branch = false;
          tag = false;
          difftool = true;
        };

        interactive = {
          diffFilter = "${pkgs.diff-so-fancy}/bin/diff-so-fancy --patch";
          singlekey = true;
        };

        log = {
          abbrevCommit = true;
          graphColors = "blue,yellow,cyan,magenta,green,red";
        };

        branch = {
          sort = "-committerdate";
        };

        tag = {
          sort = "-taggerdate";
        };

        url = git.urlRewrites;
      };

      signing = {
        signByDefault = git.signCommits;
        format = "ssh";
        key = git.signingKey;
      };

      lfs.enable = true;
    };
  };
}
