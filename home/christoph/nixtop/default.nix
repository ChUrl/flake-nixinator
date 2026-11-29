# Here goes the stuff that will only be enabled on the laptop
{
  config,
  pkgs,
  ...
}: {
  config = {
    homemodules = {
      niri.extraBinds = with config.lib.niri.actions; {
        "XF86MonBrightnessUp" = {
          action = spawn "brightnessctl" "set" "5%+";
          hotkey-overlay.hidden = true;
        };
        "XF86MonBrightnessDown" = {
          action = spawn "brightnessctl" "set" "5%-";
          hotkey-overlay.hidden = true;
        };
      };

      waybar = {
        monitors = ["eDP-1"];
        showBattery = true;
      };
    };

    home = {
      packages = with pkgs; [
        brightnessctl
      ];

      # Do not change.
      # This marks the version when NixOS was installed for backwards-compatibility.
      stateVersion = "26.11";
    };
  };
}
