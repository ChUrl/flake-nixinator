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
      {spawn-at-startup = ["waypaper" "--restore"];}
      {spawn-at-startup = ["kitty" "--hold" "fastfetch"];}
      {spawn-at-startup = ["fcitx5"];}
      {spawn-sh-at-startup = "sleep 5s && nextcloud --background";}
    ];
    description = "KDL startup nodes (spawn-at-startup / spawn-sh-at-startup) for Niri.";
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
    description = "Additional Niri keybindings merged into wayland.windowManager.niri.settings.binds.";
  };
}
