{
  config,
  lib,
  mylib,
  ...
}: let
  inherit (config.homemodules) atuin color;
in {
  options.homemodules.atuin = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf atuin.enable {
    # Persist SQLite history DB, session token, and encryption key
    homemodules.impermanence.directories = [
      ".local/share/atuin"
    ];

    # Let Atuin own Ctrl-R instead of fzf's history widget (keeps fzf's Ctrl-T/Alt-C)
    programs.fzf.historyWidget.command = lib.mkIf config.programs.fzf.enable "";

    programs.atuin = {
      enable = true;
      enableFishIntegration = config.homemodules.fish.enable;
      # Keep Fish's native Up-arrow prefix search; open Atuin TUI on Ctrl-R
      flags = ["--disable-up-arrow"];
      forceOverwriteSettings = true;

      settings = {
        auto_sync = atuin.sync.enable;
        sync_address = atuin.sync.address;
        sync_frequency = "5m";
        sync.records = true;

        update_check = false;
        style = "compact";
        inline_height = 20;
        search_mode = "fuzzy";
        filter_mode = "global";
        keymap_mode = "vim-insert";
        theme.name = "system-theme";
      };

      themes.system-theme = {
        theme.name = "system-theme";
        colors = {
          AlertInfo = color.hexS.green;
          AlertWarn = color.hexS.peach;
          AlertError = color.hexS.red;
          Annotation = color.hexS.accent;
          Base = color.hexS.text;
          Guidance = color.hexS.overlay1;
          Important = color.hexS.accentHl;
          Title = color.hexS.accent;
        };
      };
    };
  };
}
