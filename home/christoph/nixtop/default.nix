# Here goes the stuff that will only be enabled on the laptop
{
  config,
  pkgs,
  ...
}: {
  config = {
    homemodules = {
      niri.extraBinds = {
        "XF86MonBrightnessUp" = {
          _props.hotkey-overlay-title = null;
          spawn = ["brightnessctl" "set" "5%+"];
        };
        "XF86MonBrightnessDown" = {
          _props.hotkey-overlay-title = null;
          spawn = ["brightnessctl" "set" "5%-"];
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
