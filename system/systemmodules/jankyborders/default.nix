{
  config,
  lib,
  mylib,
  username,
  ...
}: let
  inherit (config.systemmodules) jankyborders;
  color = config.home-manager.users.${username}.homemodules.color;
in {
  options.systemmodules.jankyborders = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf jankyborders.enable {
    services.jankyborders = {
      enable = true;

      inherit (jankyborders) width style order hidpi blacklist;

      # Mirrors Niri's layout.border (active = accent, inactive = base)
      active_color =
        if jankyborders.activeColor != null
        then jankyborders.activeColor
        else "0xff${color.hex.accent}";
      inactive_color =
        if jankyborders.inactiveColor != null
        then jankyborders.inactiveColor
        else "0xff${color.hex.base}";
    };
  };
}
