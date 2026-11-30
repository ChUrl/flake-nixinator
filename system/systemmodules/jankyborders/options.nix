{
  lib,
  mylib,
  ...
}:
with lib; {
  enable = mkEnableOption "JankyBorders";

  width = mkOption {
    type = types.float;
    default = 4.0;
    description = "Border width in points.";
  };

  style = mkOption {
    type = types.enum ["round" "square"];
    default = "round";
    description = "Border corner style.";
  };

  order = mkOption {
    type = types.enum ["above" "below"];
    default = "below";
    description = "Draw borders above or below windows.";
  };

  hidpi = mkOption {
    type = types.bool;
    default = true;
    description = "Render borders at Retina/HiDPI resolution.";
  };

  activeColor = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = "Active border color in 0xAARRGGBB format (defaults to homemodules.color.hex.accent).";
  };

  inactiveColor = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = "Inactive border color in 0xAARRGGBB format (defaults to homemodules.color.hex.base).";
  };

  blacklist = mkOption {
    type = types.listOf types.str;
    default = [];
    description = "Application names excluded from window borders.";
  };
}
