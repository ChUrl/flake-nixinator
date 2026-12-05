{
  config,
  nixosConfig,
  lib,
  mylib,
  inputs,
  pkgs,
  ...
}: let
  inherit (config.homemodules) niri color;

  # Generate Mod+1..0 (focus) and Mod+Shift+1..0 (move) workspace bindings
  workspaceBinds = with config.lib.niri.actions; let
    nums = lib.range 1 10;
    keyFor = n:
      if n == 10
      then "0"
      else toString n;
  in
    lib.listToAttrs (
      (map (n: {
          name = "Mod+${keyFor n}";
          value = {
            action = focus-workspace n;
            hotkey-overlay =
              if n == 1
              then {title = "Focus workspace 1. Equivalent bindings for other workspaces.";}
              else {hidden = true;};
          };
        })
        nums)
      ++ (map (n: {
          name = "Mod+Shift+${keyFor n}";
          value = {
            action.move-window-to-workspace = n;
            hotkey-overlay =
              if n == 1
              then {title = "Move current window to workspace 1. Equivalent bindings for other workspaces.";}
              else {hidden = true;};
          };
        })
        nums)
    );
in {
  imports = [./desktop.nix];

  options.homemodules.niri = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf niri.enable {
    assertions = [
      {
        assertion = nixosConfig.programs.niri.enable;
        message = "Can't enable Niri config with Niri disabled!";
      }
    ];

    programs.niri = {
      # enable = true; # Enabled in system module

      settings = {
        input = {
          focus-follows-mouse = {
            enable = true;
            max-scroll-amount = "10%"; # Skip partial windows that would scroll the viewport on focus
          };

          keyboard = {
            xkb = {
              inherit (niri.keyboard) layout variant options;
            };
          };

          touchpad = {
            click-method = "clickfinger";
            tap = true;
            drag = true;
            dwt = true;
            natural-scroll = true;
            scroll-method = "two-finger";
          };
        };

        hotkey-overlay = {
          hide-not-bound = true;
          skip-at-startup = true;
        };

        prefer-no-csd = true; # Disable client-side decorations (e.g. window titlebars)

        spawn-at-startup = niri.autostart ++ niri.extraAutostart;

        workspaces = niri.workspaces;
        outputs = niri.outputs;

        cursor = {
          hide-when-typing = true;
          theme = color.cursor;
          size = color.cursorSize;
        };

        layout = {
          # This border is drawn INSIDE the window
          border = {
            enable = true;
            width = niri.borderWidth;
            active = {
              color = color.hex.accent;
            };
            inactive = {
              color = color.hex.base;
            };
          };

          # This border is drawn OUTSIDE of the focused window
          focus-ring = {
            enable = false;
          };

          # Hint where a dragged window will be inserted
          insert-hint = {
            enable = true;
            display = {
              color = color.hex.accentDim;
            };
          };

          always-center-single-column = true;

          # Heights cycled by Mod+Comma (same idea as the default 50%/100%
          # column widths, but vertical)
          preset-window-heights = [
            {proportion = 0.5;}
            {proportion = 1.0;}
          ];

          # Gaps between windows
          gaps = niri.gaps;

          # Gaps at screen borders
          struts = {
            top = 4; # Somehow the bar exclusivity doesn't work as expected
            bottom = 2;
          };

          shadow = {
            enable = true;
            draw-behind-window = true;
          };
        };

        window-rules =
          [
            # Rules for all windows
            {
              default-column-width.proportion = 0.5;
              default-window-height.proportion = 1.0;

              # Rounded corners
              clip-to-geometry = true;
              geometry-corner-radius = {
                bottom-left = niri.cornerRadius;
                bottom-right = niri.cornerRadius;
                top-left = niri.cornerRadius;
                top-right = niri.cornerRadius;
              };
            }

            # Blurred windows
            {
              matches = [
                {app-id = "^ai.opencode.desktop";}
                {app-id = "^code";}
                {app-id = "^dev.zed.Zed";}
                {app-id = "^discord";}
                {app-id = "^feishin";}
                {app-id = "^jetbrains-clion";}
                {app-id = "^jetbrains-idea";}
                {app-id = "^jetbrains-pycharm";}
                {app-id = "^jetbrains-rustrover";}
                {app-id = "^jetbrains-rider";}
                {app-id = "^jetbrains-webstorm";}
                {app-id = "^kitty";}
                {app-id = "^neovide";}
                {app-id = "^md.obsidian.Obsidian";}
                {app-id = "^signal";}
                {app-id = "^steam";}
              ];

              opacity = 0.9;
              background-effect.blur = true;
            }

            # Floating + unmaximized windows
            {
              matches = [
                {app-id = "^com.github.finefindus.eyedropper";}
                {app-id = "^re.sonny.Junction";}
              ];

              open-maximized = false;
              open-floating = true;
            }

            # Specific floating windows
            {
              matches = [{app-id = "^re.sonny.Junction";}];
              default-column-width.fixed = 500;
              default-window-height.fixed = 250;
            }
            {
              matches = [{app-id = "^com.github.finefindus.eyedropper";}];
              default-column-width.fixed = 250;
              default-window-height.fixed = 500;
            }

            # Rules for specific windows
            {
              matches = [
                {app-id = "^code";}
                {app-id = "^dev.zed.Zed";}
                {app-id = "^jetbrains-clion";}
                {app-id = "^jetbrains-idea";}
                {app-id = "^jetbrains-pycharm";}
                {app-id = "^jetbrains-rustrover";}
                {app-id = "^jetbrains-rider";}
                {app-id = "^jetbrains-webstorm";}
                {app-id = "^neovide";}
              ];
              open-on-workspace = "2";
              open-maximized = true;
              open-focused = true;
            }
            {
              matches = [{app-id = "^code-url-handler";}];
              open-on-workspace = "2";
              open-floating = true;
            }
            {
              matches = [{app-id = "^md.obsidian.Obsidian";}];
              open-on-workspace = "3";
              open-focused = true;
            }
            {
              matches = [{app-id = "^Zotero";}];
              open-on-workspace = "3";
              open-focused = true;
            }
            {
              matches = [{app-id = "^firefox";}];
              open-on-workspace = "4";
              open-maximized = true;
            }
            {
              matches = [{app-id = "^Google-chrome";}];
              open-on-workspace = "4";
            }
            {
              matches = [{app-id = "^chromium-browser";}];
              open-on-workspace = "4";
            }
            {
              matches = [{app-id = "^org.qutebrowser.qutebrowser";}];
              open-on-workspace = "4";
            }
            {
              matches = [{app-id = "^steam";}];
              open-on-workspace = "5";
            }
            {
              matches = [{app-id = "^steam_app_(.+)";}];
              open-on-workspace = "6";
              open-floating = true;
              open-maximized = true;
            }
            {
              matches = [
                {app-id = "^factorio";}
                {app-id = "^RimworldLinux";}
              ];
              open-on-workspace = "6";
              open-maximized = true;
            }
            {
              matches = [{app-id = "^signal";}];
              open-on-workspace = "7";
              open-maximized = true;
            }
            {
              matches = [{app-id = "^feishin";}];
              open-on-workspace = "8";
              open-maximized = true;
            }
            {
              matches = [{app-id = "^discord";}];
              open-on-workspace = "9";
              open-maximized = true;
            }
          ]
          ++ niri.extraWindowRules;

        layer-rules = [
          {
            # Waybar rounded corners background clipping fix
            matches = [{namespace = "waybar";}];
            opacity = 0.99;
            shadow = {
              enable = true;
              draw-behind-window = true;
            };

            background-effect.blur = true;
          }
        ];

        debug = {
          # Allows notification actions and window activation from Noctalia.
          honor-xdg-activation-with-invalid-serial = [];
        };

        binds = with config.lib.niri.actions; let
          sessionMenu = mylib.rofi.mkMenu {
            prompt = "Session";
            layers = [
              {
                "󰤂  Poweroff" = "poweroff";
                "󰜉  Reboot" = "reboot";
                "󰌾  Lock" = "loginctl lock-session";
                "  Exit Niri" = "niri msg action quit";
              }
            ];
            prompts = ["Select Session Action"];
            rofiCmd = "walker -d";
          };
          wallpaperMenu = mylib.rofi.mkMenu {
            prompt = "Wallpaper";
            layers = [
              "eza -1 ${config.paths.nixflake}/wallpapers"
            ];
            prompts = ["Select Wallpaper"];
            # Use waypaper instead of swww directly, so the chosen wallpaper will be restored after reboot
            command = "waypaper --wallpaper ${config.paths.nixflake}/wallpapers/$OPTION0";
            rofiCmd = "walker -d";
          };
          lecturesMenu = mylib.rofi.mkMenu {
            prompt = "Lecture";
            layers = [
              "eza -1 -D ~/Notes/TU"
              "eza -1 -D ~/Notes/TU/$OPTION0"
              "eza -1 ~/Notes/TU/$OPTION0/$OPTION1 | grep '.pdf'"
            ];
            prompts = [
              "Select Lecture"
              "Select Subfolder"
              "Select Deck"
            ];
            command = "xdg-open ~/Notes/TU/$OPTION0/$OPTION1/$OPTION2";
            rofiCmd = "walker -d";
          };
          screenshotMenu = mylib.rofi.mkMenu {
            prompt = "Screenshot";
            layers = [
              {
                # -p: Show pointer
                # -d: Write to disk
                "󰹑  Take Region Screenshot" = "niri msg action screenshot -p false";
                "󰹑  Take Window Screenshot" = "niri msg action screenshot-window -p false -d true";
                "󰹑  Take Full-Screen Screenshot" = "niri msg action screenshot-screen -p false -d true";
              }
            ];
            prompts = ["Execute Screenshot Action"];
            rofiCmd = "walker -d";
          };
          sshMenu = mylib.rofi.mkMenu {
            prompt = "SSH";
            layers = [
              "grep -E '^Host ' ~/.ssh/config | awk '{print $2}'"
            ];
            prompts = ["Select Host"];
            command = "kitty ssh $OPTION0";
            rofiCmd = "walker -d";
          };
          projectMenu = mylib.rofi.mkMenu {
            prompt = "Project";
            layers = [
              "eza -1 -D ~/Projects"
            ];
            prompts = ["Select Project"];
            command = "neovide ~/Projects/$OPTION0";
            rofiCmd = "walker -d";
          };
          globalMenu = mylib.rofi.mkMenu {
            prompt = "Global";
            layers = [
              {
                "  Control Session" = "${sessionMenu}/bin/rofi-menu-Session";
                "󰸉  Change Wallpaper" = "${wallpaperMenu}/bin/rofi-menu-Wallpaper";
                "󰋗  View Keybindings" = "niri msg action show-hotkey-overlay";
                "  Open Lecture Material" = "${lecturesMenu}/bin/rofi-menu-Lecture";
                "󰹑  Screenshot" = "${screenshotMenu}/bin/rofi-menu-Screenshot";
                "  Color Picker" = "hyprpicker --autocopy";
                "󰣀  SSH" = "${sshMenu}/bin/rofi-menu-SSH";
                "  Open Project" = "${projectMenu}/bin/rofi-menu-Project";
              }
            ];
            prompts = ["Select Action"];
            rofiCmd = "walker -d";
          };
        in
          {
            # DMenu
            "Mod+Shift+A" = {
              action = spawn "walker" "-m" "providerlist";
              hotkey-overlay.title = "Toggle the launcher.";
            };
            "Mod+A" = {
              action = spawn "walker" "-m" "desktopapplications";
              hotkey-overlay.title = "Toggle the application launcher.";
            };
            "Mod+C" = {
              action = spawn "walker" "-m" "clipboard";
              hotkey-overlay.title = "Show clipboard history.";
            };
            "Mod+Escape" = {
              action = spawn "${sessionMenu}/bin/rofi-menu-Session";
              hotkey-overlay.title = "Toggle the session menu.";
            };
            "Mod+Ctrl+L" = {
              action = spawn "loginctl" "lock-session";
              hotkey-overlay.title = "Lock the session.";
            };
            "Mod+W" = {
              action = spawn "${wallpaperMenu}/bin/rofi-menu-Wallpaper";
              hotkey-overlay.title = "Open wallpaper menu.";
            };
            "Mod+D" = {
              action = spawn "${globalMenu}/bin/rofi-menu-Global";
              hotkey-overlay.title = "Open global menu.";
            };

            # Applications
            "Mod+Ctrl+W" = {
              action = spawn "waypaper";
              hotkey-overlay.title = "Open waypaper.";
            };
            "Mod+Shift+W" = {
              action = spawn "waypaper" "--random";
              hotkey-overlay.title = "Select random wallpaper.";
            };
            "Mod+T" = {
              action = spawn "kitty";
              hotkey-overlay.title = "Spawn Kitty.";
            };
            "Mod+E" = {
              action = spawn "kitty" "--title=Yazi" "yazi";
              hotkey-overlay.title = "Spawn Yazi.";
            };
            "Mod+B" = {
              action = spawn "kitty" "--title=Btop" "btop";
              hotkey-overlay.title = "Spawn Btop.";
            };
            "Mod+R" = {
              action = spawn "kitty" "--title=Rmpc" "rmpc";
              hotkey-overlay.title = "Spawn Rmpc.";
            };
            "Mod+N" = {
              action = spawn "neovide";
              hotkey-overlay.title = "Spawn Neovide.";
            };
            "Mod+Ctrl+N" = {
              action = spawn "kitty" "--title=Navi" "navi";
              hotkey-overlay.title = "Call Navi for help.";
            };
            "Mod+Shift+N" = {
              action = spawn "neovide" "${config.paths.dotfiles}/navi/christoph.cheat";
              hotkey-overlay.title = "Edit the Navi cheats.";
            };
            "Mod+Shift+F" = {
              action = spawn "neovide" "${config.paths.nixflake}/flake.nix";
              hotkey-overlay.title = "Edit the NixFlake.";
            };

            # Screenshots
            "Mod+S" = {
              action = spawn "${screenshotMenu}/bin/rofi-menu-Screenshot";
              hotkey-overlay.title = "Screenshot menu.";
            };
            "Mod+Ctrl+S" = {
              action.screenshot-screen = {
                write-to-disk = true;
                show-pointer = false;
              };
              hotkey-overlay.title = "Take a screenshot of the current screen.";
            };
            "Mod+Shift+S" = {
              action.screenshot = {
                show-pointer = false;
              };
              hotkey-overlay.title = "Take a screenshot of a region.";
            };

            # Niri
            "Mod+Shift+Slash" = {
              action = show-hotkey-overlay;
              hotkey-overlay.hidden = true;
            };

            # Audio
            "XF86AudioRaiseVolume" = {
              action = spawn "wpctl" "set-volume" "-l" "1.5" "@DEFAULT_AUDIO_SINK@" "5%+";
              hotkey-overlay.hidden = true;
            };
            "XF86AudioLowerVolume" = {
              action = spawn "wpctl" "set-volume" "-l" "1.5" "@DEFAULT_AUDIO_SINK@" "5%-";
              hotkey-overlay.hidden = true;
            };
            "XF86AudioPlay" = {
              action = spawn "playerctl" "play-pause";
              hotkey-overlay.hidden = true;
            };
            "XF86AudioPrev" = {
              action = spawn "playerctl" "previous";
              hotkey-overlay.hidden = true;
            };
            "XF86AudioNext" = {
              action = spawn "playerctl" "next";
              hotkey-overlay.hidden = true;
            };

            # Niri windows
            "Mod+Q" = {
              action = close-window;
              hotkey-overlay.title = "Close the current window.";
            };
            "Mod+F" = {
              action = fullscreen-window;
              hotkey-overlay.title = "Toggle between fullscreen and tiled window.";
            };
            "Mod+Equal" = {
              action = set-column-width "+10%";
              hotkey-overlay.title = "Increase column width";
            };
            "Mod+Minus" = {
              action = set-column-width "-10%";
              hotkey-overlay.title = "Decrease column width";
            };
            "Mod+Shift+Equal" = {
              action = set-window-height "+10%";
              hotkey-overlay.title = "Increase column height";
            };
            "Mod+Shift+Minus" = {
              action = set-window-height "-10%";
              hotkey-overlay.title = "Decrease column height";
            };
            "Mod+Shift+M" = {
              action = set-column-width "50%";
              hotkey-overlay.title = "Set column width to 50%";
            };
            "Mod+M" = {
              action = maximize-column;
              hotkey-overlay.title = "Maximize column.";
            };
            "Mod+Comma" = {
              action = switch-preset-window-height;
              hotkey-overlay.title = "Toggle column height between 50% and 100%.";
            };
            "Mod+Shift+Comma" = {
              action = set-window-height "100%";
              hotkey-overlay.title = "Set column height to 100%.";
            };
            "Mod+V" = {
              action = toggle-window-floating;
              hotkey-overlay.title = "Toggle between floating and tiled window.";
            };
            "Mod+O" = {
              action = toggle-overview;
              hotkey-overlay.title = "Toggle overlay.";
            };
            "Mod+P" = {
              action = spawn "nirius" "toggle-follow-mode";
              hotkey-overlay.title = "Toggle follow-mode (pin window across workspaces).";
            };
            "Mod+U" = {
              action = spawn "nirius" "scratchpad-show";
              hotkey-overlay.title = "Show or hide scratchpad window.";
            };
            "Mod+Shift+U" = {
              action = spawn "nirius" "scratchpad-toggle";
              hotkey-overlay.title = "Toggle window in/out of scratchpad.";
            };
            "Mod+I" = {
              action = spawn "nirius" "focus-marked";
              hotkey-overlay.title = "Focus marked window.";
            };
            "Mod+Shift+I" = {
              action = spawn "nirius" "toggle-mark";
              hotkey-overlay.title = "Mark or unmark focused window.";
            };
            "Mod+H" = {
              action = focus-column-or-monitor-left;
              hotkey-overlay.title = "Focus column on the left. Equivalent bindings for other directions.";
            };
            "Mod+J" = {
              action = focus-window-or-workspace-down;
              hotkey-overlay.hidden = true;
            };
            "Mod+K" = {
              action = focus-window-or-workspace-up;
              hotkey-overlay.hidden = true;
            };
            "Mod+L" = {
              action = focus-column-or-monitor-right;
              hotkey-overlay.hidden = true;
            };
            "Mod+WheelScrollUp" = {
              action = focus-column-left;
              hotkey-overlay.title = "Focus column on the left. Equivalent binding for other direction.";
            };
            "Mod+WheelScrollDown" = {
              action = focus-column-right;
              hotkey-overlay.hidden = true;
            };
            "Mod+Shift+WheelScrollUp" = {
              action = focus-workspace-up;
              hotkey-overlay.title = "Focus previous workspace. Equivalent binding for other direction.";
            };
            "Mod+Shift+WheelScrollDown" = {
              action = focus-workspace-down;
              hotkey-overlay.hidden = true;
            };
            "Mod+Shift+H" = {
              action = consume-or-expel-window-left;
              hotkey-overlay.title = "Consume the window from the left into this column, or expel this window into a column on the left.";
            };
            "Mod+Shift+J" = {
              action = move-window-down;
              hotkey-overlay.hidden = true;
            };
            "Mod+Shift+K" = {
              action = move-window-up;
              hotkey-overlay.hidden = true;
            };
            "Mod+Shift+L" = {
              action = consume-or-expel-window-right;
              hotkey-overlay.hidden = true;
            };
          }
          // workspaceBinds
          // niri.extraBinds;
      };
    };
  };
}
