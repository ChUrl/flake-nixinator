{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) swaync color niri;
  # Align with Niri's tiled window edges (struts: top 4 / bottom 2, plus gaps)
  marginTop = 4 + niri.gaps;
  marginRight = niri.gaps;
  marginBottom = 2 + niri.gaps;
  # Upstream .notification-background adds 6px top padding per row
  floatingTopPad = lib.max 0 (marginTop - 6);
in {
  options.homemodules.swaync = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf swaync.enable {
    assertions = [
      {
        assertion = !config.services.dunst.enable;
        message = "Can't enable both swaync and dunst notification daemons!";
      }
    ];

    services.swaync = {
      enable = true;

      settings = {
        "$schema" = "${pkgs.swaynotificationcenter}/etc/xdg/swaync/configSchema.json";
        positionX = "right";
        positionY = "top";
        layer = "overlay";
        control-center-layer = "top";
        layer-shell = true;
        cssPriority = "user";

        control-center-margin-top = marginTop;
        control-center-margin-bottom = marginBottom;
        control-center-margin-right = marginRight;
        control-center-margin-left = 0;
        control-center-width = 420;
        notification-window-width = 400;

        notification-2fa-action = true;
        notification-inline-replies = true;
        notification-grouping = true;
        notification-body-image-height = 100;
        notification-body-image-width = 200;

        timeout = 8;
        timeout-low = 5;
        timeout-critical = 0;

        fit-to-screen = true;
        keyboard-shortcuts = true;
        image-visibility = "when-available";
        transition-time = 200;
        hide-on-clear = true;
        hide-on-action = true;

        widgets = [
          "title"
          "dnd"
          "notifications"
        ];

        widget-config = {
          title = {
            text = "Notifications";
            clear-all-button = true;
            button-text = "Clear All";
          };
          dnd = {
            text = "Do Not Disturb";
          };
        };
      };

      style = ''
        @import url("file://${pkgs.swaynotificationcenter}/etc/xdg/swaync/style.css");

        :root {
          --cc-bg: rgba(${color.rgbS.mantle}, 0.92);
          --noti-border-color: ${color.hexS.green};
          --noti-bg: ${color.rgbS.base};
          --noti-bg-alpha: 0.95;
          --noti-bg-darker: ${color.hexS.mantle};
          --noti-bg-hover: ${color.hexS.surface0};
          --noti-bg-focus: rgba(${color.rgbS.surface0}, 0.8);
          --noti-close-bg: ${color.hexS.surface1};
          --noti-close-bg-hover: ${color.hexS.red};
          --text-color: ${color.hexS.text};
          --text-color-disabled: ${color.hexS.overlay1};
          --bg-selected: ${color.hexS.accent};
          --border-radius: 8px;
        }

        * {
          font-family: ${color.font};
        }

        .control-center {
          background: var(--cc-bg);
          color: var(--text-color);
          border: 2px solid ${color.hexS.accent};
          border-radius: 10px;
        }

        .floating-notifications {
          padding-top: ${toString floatingTopPad}px;
        }

        .floating-notifications .notification-row .notification-background {
          padding: 6px ${toString marginRight}px 6px 12px;
        }

        .notification-row .notification-background .notification {
          background: rgba(${color.rgbS.base}, 0.95);
          border: 2px solid ${color.hexS.green};
          border-radius: 8px;
        }

        .notification-row .notification-background .notification.critical {
          border-color: ${color.hexS.red};
        }

        .notification-row .notification-background .notification .notification-action {
          background: ${color.hexS.surface0};
          color: ${color.hexS.text};
          border: 1px solid ${color.hexS.surface1};
          border-radius: 6px;
        }

        .notification-row .notification-background .notification .notification-action:hover {
          background: ${color.hexS.accent};
          color: ${color.hexS.mantle};
        }

        .widget-title {
          color: ${color.hexS.text};
          font-weight: bold;
        }

        .widget-title > button {
          background: ${color.hexS.surface0};
          color: ${color.hexS.text};
          border: 1px solid ${color.hexS.surface1};
          border-radius: 6px;
        }

        .widget-title > button:hover {
          background: ${color.hexS.red};
          color: ${color.hexS.mantle};
        }

        .widget-dnd {
          color: ${color.hexS.text};
        }

        .widget-dnd > switch {
          background: ${color.hexS.surface1};
          border-radius: 12px;
        }

        .widget-dnd > switch:checked {
          background: ${color.hexS.accent};
        }
      '';
    };
  };
}
