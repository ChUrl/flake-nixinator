{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Firefox";
  wayland = mkBoolOption false "Enable firefox wayland support";
  vaapi = mkBoolOption false "Enable firefox vaapi support";
  disableTabBar = mkBoolOption false "Disable the firefox tab bar (for TST)";
  textfox = mkBoolOption false "Enable the TextFox theme";

  themeExtension = mkOption {
    type = types.nullOr types.package;
    default = null;
    description = "Optional theme extension package override (defaults to catppuccin-mocha-mauve when color.isDark).";
  };

  extraExtensions = mkOption {
    type = types.listOf types.package;
    default = [];
    description = "Additional Firefox extension packages.";
  };
}
