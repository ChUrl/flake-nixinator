{
  lib,
  mylib,
  ...
}:
with lib; {
  enable = mkEnableOption "Paneru";

  modifier = mkOption {
    type = types.str;
    default = "lalt";
    description = ''
      Primary modifier key for Paneru keybindings and scroll-stepping.
      Defaults to "lalt" (Left Option) so Right Option remains free for
      AltGr/umlaut input (us-altgr-intl).
    '';
  };

  gaps = mkOption {
    type = types.int;
    default = 8;
    description = "Uniform gap in pixels between windows and around screen edges (mirrors homemodules.niri.gaps).";
  };

  showMenuBarIcon = mkOption {
    type = types.bool;
    default = true;
    description = "Show the Paneru menu bar item (workspace indicator and Copy Window Rule).";
  };

  extraOptions = mkOption {
    type = types.attrs;
    default = {};
    description = "Additional settings merged into services.paneru.settings.options.";
  };

  extraBindings = mkOption {
    type = types.attrs;
    default = {};
    description = "Additional keybindings merged into services.paneru.settings.bindings.";
  };

  extraWindows = mkOption {
    type = types.attrsOf types.attrs;
    default = {};
    description = "Additional window rules merged into services.paneru.settings.windows.";
  };
}
