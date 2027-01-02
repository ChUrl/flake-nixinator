{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) lazygit color;
in {
  options.homemodules.lazygit = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf lazygit.enable {
    homemodules.impermanence.directories = [".local/state/lazygit"];
    programs.lazygit = {
      enable = true;
      settings = {
        notARepository = "quit";
        update.method = "never";

        git = {
          overrideGpg = true; # Allow editing past signed commits
          branchLogs = [
            {customLogCommand = "git log --all --graph --pretty=format:'%C(magenta)%h %C(white) %an  %ar%C(auto)  %D%n%s%n'";}
            {}
          ];
          parseEmoji = true;
        };

        gui = {
          timeFormat = "2006-01-02";
          shortTimeFormat = "15:04";
          border = "rounded";
          nerdFontsVersion = "3"; # Show icons
          separateStagedAndUnstagedFiles = false;
          colorScheme =
            if color.isDark
            then "dark"
            else "light";

          theme = {
            activeBorderColor = [color.hexS.accent "bold"];
            inactiveBorderColor = [color.hexS.overlay0];

            defaultFgColor = [color.hexS.text];
            optionsTextColor = [color.hexS.accentDim];

            selectedLineBgColor = [color.hexS.surface0];
            inactiveViewSelectedLineBgColor = [color.hexS.surface0];

            cherryPickedCommitBgColor = [color.hexS.green];
            cherryPickedCommitFgColor = [color.hexS.blue];

            unstagedChangesColor = [color.hexS.red];
          };
        };
      };
    };
  };
}
