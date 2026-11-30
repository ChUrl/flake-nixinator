{
  config,
  lib,
  mylib,
  username,
  ...
}: let
  inherit (config.systemmodules) paneru sketchybar;
  color = config.home-manager.users.${username}.homemodules.color;

  showMenuBar =
    if paneru.showMenuBarIcon != null
    then paneru.showMenuBarIcon
    else !sketchybar.enable;

  mod = paneru.modifier;

  # Paneru insets each window on all four sides by horizontal_padding/vertical_padding
  # (so adjacent windows get 2 * inset between them) and adds [padding] at screen edges.
  # Splitting `gaps` in half gives a uniform `paneru.gaps` px both between windows and at edges.
  windowInset = paneru.gaps / 2;
  edgePadding = paneru.gaps - windowInset;

  # Mirror Niri's Mod+1..9 (focus) and Mod+Shift+1..9 (move) bindings onto
  # native macOS Spaces (Desktops) so keyboard switching stays aligned with
  # native 4-finger Space swipes and 3-finger Mission Control.
  desktopBinds = let
    nums = lib.range 1 9;
  in
    lib.listToAttrs (
      (map (n: {
          name = "desktop_focus_${toString n}";
          value = "${mod} - ${toString n}";
        })
        nums)
      ++ (map (n: {
          name = "desktop_move_${toString n}";
          value = "${mod} + shift - ${toString n}";
        })
        nums)
    );
in {
  options.systemmodules.paneru = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf paneru.enable {
    services.paneru = {
      enable = true;

      settings = {
        options =
          {
            # Mirror Niri's focus-follows-mouse (with 10% hidden threshold, matching max-scroll-amount = "10%")
            focus_follows_mouse = true;
            mouse_follows_focus = false;
            window_hidden_ratio = 0.1;

            # Column width / stack height presets (Niri uses 50%/100% + incremental resize)
            preset_column_widths = [0.33 0.5 0.66 1.0];
            preset_stack_heights = [0.33 0.5 0.66];
            window_resize_cycle = false;

            auto_center = false;
            remember_display_setups = true;
            reap_empty_workspaces = true;
            create_virtual_workspace_automatically = false;
          }
          // lib.optionalAttrs sketchybar.enable {
            # Reserve vertical space for the floating SketchyBar so tiled windows
            # sit cleanly `paneru.gaps` px below the bar.
            menubar_height = sketchybar.height + sketchybar.yOffset;
          }
          // paneru.extraOptions;

        padding = {
          top = edgePadding;
          bottom = edgePadding;
          left = edgePadding;
          right = edgePadding;
        };

        # Intentionally omit fingers_count / overview_fingers so Paneru does not
        # intercept macOS's native 4-finger Space switching or 3-finger Mission
        # Control overview. `gesture.direction` also controls `[swipe.scroll]`
        # direction, so "Reversed" aligns lalt + 2-finger swipe with natural scroll.
        swipe = {
          continuous = false;
          gesture = {
            direction = "Reversed";
          };
          scroll = {
            # Mirror Niri's Mod+WheelScroll (columns) and Mod+Shift+WheelScroll (workspaces)
            modifier = mod;
            window_step = true;
            vertical_modifier = "shift";
          };
        };

        decorations = {
          menu = {
            enabled = showMenuBar;
          };

          tab_indicator = {
            enabled = true;
            position = "left";
            active_color = color.hexS.accent;
            inactive_color = color.hexS.surface1;
          };
        };

        bindings =
          desktopBinds
          // {
            # Focus (mirrors Niri Mod+H/J/K/L)
            window_focus_west = "${mod} - h";
            window_focus_south = "${mod} - j";
            window_focus_north = "${mod} - k";
            window_focus_east = "${mod} - l";

            # Move / swap (mirrors Niri Mod+Shift+H/J/K/L)
            window_swap_west = "${mod} + shift - h";
            window_swap_south = "${mod} + shift - j";
            window_swap_north = "${mod} + shift - k";
            window_swap_east = "${mod} + shift - l";

            # Column stacking & consume/expel (Niri's Mod+Shift+H/L consume/expel)
            window_stack = "${mod} - leftbracket";
            window_consume = "${mod} - rightbracket";
            window_unstack = "${mod} + shift - leftbracket";
            window_expel = "${mod} + shift - rightbracket";
            window_tabbeddisplay = "${mod} - t";

            # Sizing (mirrors Niri Mod+M, Mod+Equal/Minus, Mod+Comma)
            window_fullwidth = "${mod} - m";
            window_center = "${mod} + shift - m";
            window_grow = "${mod} - equal";
            window_shrink = "${mod} - minus";
            window_vertical_grow = "${mod} + shift - equal";
            window_vertical_shrink = "${mod} + shift - minus";
            window_vertical_resize = "${mod} - comma";
            window_equalize = "${mod} + shift - comma";

            # Floating & overview (mirrors Niri Mod+V, Mod+O)
            window_manage = "${mod} - v";
            overview = "${mod} - o";

            # Native Space helpers (complementing 4-finger swipe)
            desktop_create_focus = "${mod} + ctrl - n";
            desktop_destroy = "${mod} + ctrl - w";

            # Utility
            window_copyrule = "${mod} + ctrl - c";
            restart = "${mod} + ctrl - r";
            quit = "${mod} + ctrl - q";
          }
          // paneru.extraBindings;

        # Sensible macOS floating defaults (dialogs, utilities, PiP) plus uniform
        # inter-window gaps. Paneru resolves each [windows.*] field independently via
        # find_map, so `gaps` only sets padding and does not interfere with floating
        # or width rules.
        windows =
          (lib.optionalAttrs (windowInset > 0) {
            gaps = {
              title = ".*";
              horizontal_padding = windowInset;
              vertical_padding = windowInset;
            };
          })
          // {
            dialogs = {
              title = ".*";
              subrole = "AXDialog";
              floating = true;
            };
            floating_windows = {
              title = ".*";
              subrole = "AXFloatingWindow";
              floating = true;
            };
            system_settings = {
              title = ".*";
              bundle_id = "com.apple.systempreferences";
              floating = true;
            };
            calculator = {
              title = ".*";
              bundle_id = "com.apple.calculator";
              floating = true;
            };
            archive_utility = {
              title = ".*";
              bundle_id = "com.apple.archiveutility";
              floating = true;
            };
            picture_in_picture = {
              title = "^Picture[- ]in[- ]Picture$";
              floating = true;
            };
            raycast = {
              title = ".*";
              bundle_id = "com.raycast.macos";
              floating = true;
            };
            keepassium = {
              title = ".*";
              bundle_id = "com.keepassium.macos";
              floating = true;
            };
          }
          // paneru.extraWindows;
      };
    };
  };
}
