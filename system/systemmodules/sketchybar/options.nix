{
  lib,
  mylib,
  ...
}:
with lib; {
  enable = mkEnableOption "SketchyBar";

  height = mkOption {
    type = types.int;
    default = 36;
    description = "Bar height in points (mirrors Waybar height).";
  };

  yOffset = mkOption {
    type = types.int;
    default = 8;
    description = "Vertical offset from the top screen edge in points.";
  };

  margin = mkOption {
    type = types.int;
    default = 8;
    description = "Horizontal margin from the left and right screen edges in points.";
  };

  cornerRadius = mkOption {
    type = types.int;
    default = 10;
    description = "Outer bar corner radius in points (mirrors Waybar border-radius).";
  };

  borderWidth = mkOption {
    type = types.int;
    default = 2;
    description = "Outer bar border width in points (mirrors Waybar border-width).";
  };

  blurRadius = mkOption {
    type = types.int;
    default = 20;
    description = "Backdrop blur radius for the bar.";
  };

  iconFont = mkOption {
    type = types.str;
    default = "JetBrainsMono Nerd Font";
    description = "Font family used for Nerd Font glyphs.";
  };

  labelFont = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = "Font family used for text labels (defaults to homemodules.color.font).";
  };

  weather = {
    enable = mkOption {
      type = types.bool;
      default = true;
      description = "Show a weather pill (fetched from wttr.in, clicking opens Apple Weather).";
    };

    location = mkOption {
      type = types.str;
      default = "";
      description = "Optional wttr.in location query (empty string auto-detects via IP).";
    };
  };
}
