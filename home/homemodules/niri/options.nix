{
  lib,
  mylib,
  ...
}:
with lib; {
  enable = mkEnableOption "Niri";

  keyboard = {
    layout = mkOption {
      type = types.str;
      default = "us";
      description = "XKB keyboard layout.";
    };
    variant = mkOption {
      type = types.str;
      default = "altgr-intl";
      description = "XKB keyboard variant.";
    };
    options = mkOption {
      type = types.str;
      default = "nodeadkeys";
      description = "XKB keyboard options.";
    };
  };

  outputs = mkOption {
    type = types.attrsOf types.attrs;
    default = {};
    description = "Per-output Niri display configurations (mode, position, focus-at-startup, etc.).";
  };

  workspaces = mkOption {
    type = types.attrsOf types.attrs;
    default = {};
    description = "Named Niri workspace definitions (e.g. open-on-output assignments).";
  };

  gaps = mkOption {
    type = types.int;
    default = 8;
    description = "Gaps between windows in pixels.";
  };

  borderWidth = mkOption {
    type = types.int;
    default = 2;
    description = "Window border width in pixels.";
  };

  cornerRadius = mkOption {
    type = types.float;
    default = 8.0;
    description = "Window corner radius in pixels.";
  };

  autostart = mkOption {
    type = types.listOf types.attrs;
    default = [
      {argv = ["waypaper" "--restore"];}
      {argv = ["kitty" "--hold" "fastfetch"];}
      {argv = ["fcitx5"];}
      {sh = "sleep 5s && nextcloud --background";}
    ];
    description = "Commands spawned at Niri startup (programs.niri.settings.spawn-at-startup).";
  };

  extraAutostart = mkOption {
    type = types.listOf types.attrs;
    default = [];
    description = "Additional host-specific startup commands appended to autostart.";
  };

  extraWindowRules = mkOption {
    type = types.listOf types.attrs;
    default = [];
    description = "Additional Niri window-rules appended to the default set.";
  };

  extraBinds = mkOption {
    type = types.attrs;
    default = {};
    description = "Additional Niri keybindings merged into programs.niri.settings.binds.";
  };
}
