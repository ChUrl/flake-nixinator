{
  config,
  lib,
  mylib,
  ...
}: let
  inherit (config.homemodules) dunst color;
in {
  options.homemodules.dunst = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf dunst.enable {
    assertions = [
      {
        assertion = !config.services.swaync.enable;
        message = "Can't enable both dunst and swaync notification daemons!";
      }
    ];

    services.dunst = {
      enable = true;

      iconTheme.package = color.iconPackage;
      iconTheme.name = color.iconTheme;

      settings = {
        global = {
          follow = "keyboard";
          font = "${color.font} 11";
          offset = "9x11";
          background = color.hexS.base;
          foreground = color.hexS.text;
          frame_width = 2;
          corner_radius = 8;
          separator_color = "frame";
        };

        urgency_low = {
          frame_color = color.hexS.green;
        };

        urgency_normal = {
          frame_color = color.hexS.green;
        };

        urgency_critical = {
          frame_color = color.hexS.red;
        };
      };
    };
  };
}
