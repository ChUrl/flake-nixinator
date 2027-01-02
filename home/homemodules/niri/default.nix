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
  hasGsr = nixosConfig.programs.gpu-screen-recorder.enable;

  screenrecord = pkgs.writeShellScriptBin "screenrecord" ''
    set -eu

    export PATH="/run/wrappers/bin:$PATH"

    sock="''${XDG_RUNTIME_DIR:-/tmp}/screenrecord.sock"
    meta="''${XDG_RUNTIME_DIR:-/tmp}/screenrecord.meta"
    paused_file="''${XDG_RUNTIME_DIR:-/tmp}/screenrecord.paused"
    log_file="''${XDG_RUNTIME_DIR:-/tmp}/screenrecord.log"
    out_dir="$HOME/Videos"

    gsr="${pkgs.gpu-screen-recorder}/bin/gpu-screen-recorder"
    gsr_cli="${pkgs.gpu-screen-recorder}/bin/gsr-cli"
    notify="${pkgs.libnotify}/bin/notify-send"
    jq_bin="${pkgs.jq}/bin/jq"
    pkill_bin="${pkgs.procps}/bin/pkill"
    setsid_bin="${pkgs.util-linux}/bin/setsid"
    niri_bin="${nixosConfig.programs.niri.package}/bin/niri"

    signal_waybar() {
      "$pkill_bin" -RTMIN+9 waybar 2>/dev/null || true
    }

    is_running() {
      [ -S "$sock" ] && "$gsr_cli" -ipc "$sock" status >/dev/null 2>&1
    }

    fmt_elapsed() {
      secs=$1
      [ "$secs" -ge 0 ] || secs=0
      printf '%02d:%02d' $((secs / 60)) $((secs % 60))
    }

    start_recording() {
      target="''${1:-focused}"
      audio="''${2:-desktop}"

      if is_running; then
        "$notify" -a "Screen Recorder" "Already recording" "Stop the current recording first (Mod+Shift+R)."
        exit 1
      fi

      source="$target"
      if [ "$target" = "focused" ]; then
        source=$("$niri_bin" msg --json focused-output 2>/dev/null | "$jq_bin" -r '.name // empty' || true)
        [ -n "$source" ] || source="screen"
      fi

      mkdir -p "$out_dir"
      stamp=$(date +%F_%H-%M-%S)
      out="$out_dir/rec-$stamp.mp4"

      audio_args=()
      case "$audio" in
        desktop) audio_args=(-a default_output) ;;
        both) audio_args=(-a "default_output|default_input") ;;
        none) ;;
        *)
          "$notify" -u critical -a "Screen Recorder" "Invalid audio mode: $audio"
          exit 1
          ;;
      esac

      rm -f "$paused_file" "$log_file"
      printf '%s\t%s\t%s\n' "$(date +%s)" "$source" "$out" > "$meta"

      "$setsid_bin" -f "${pkgs.bash}/bin/bash" -c '
        "$1" -w "$2" -f 60 -c mp4 -o "$3" -ipc "$4" "''${@:8}" >"$7" 2>&1
        rm -f "$5" "$6"
        "'"$pkill_bin"'" -RTMIN+9 waybar 2>/dev/null || true
      ' _ "$gsr" "$source" "$out" "$sock" "$meta" "$paused_file" "$log_file" "''${audio_args[@]}" </dev/null >/dev/null 2>&1

      # Wait briefly for the IPC socket so instant failures surface cleanly
      i=0
      while [ "$i" -lt 15 ]; do
        if is_running; then
          signal_waybar
          "$notify" -a "Screen Recorder" "Recording started" "Target: $source ($audio audio)"
          exit 0
        fi
        sleep 0.1
        i=$((i + 1))
      done

      signal_waybar
      if [ ! -f "$meta" ]; then
        err=$(tail -n 1 "$log_file" 2>/dev/null || true)
        "$notify" -u critical -a "Screen Recorder" "Recording failed" "''${err:-Could not start gpu-screen-recorder.}"
        exit 1
      fi
    }

    stop_recording() {
      if ! is_running; then
        rm -f "$meta" "$paused_file"
        signal_waybar
        "$notify" -a "Screen Recorder" "Not recording"
        exit 0
      fi

      saved=$("$gsr_cli" -ipc "$sock" stop 2>/dev/null || true)
      rm -f "$meta" "$paused_file"
      signal_waybar

      if [ -n "$saved" ]; then
        "$notify" -a "Screen Recorder" "Recording saved" "$saved"
      else
        "$notify" -a "Screen Recorder" "Recording stopped"
      fi
    }

    toggle_pause() {
      if ! is_running; then
        "$notify" -a "Screen Recorder" "Not recording"
        exit 1
      fi

      "$gsr_cli" -ipc "$sock" toggle-pause >/dev/null
      if [ -f "$paused_file" ]; then
        paused_at=$(cat "$paused_file" 2>/dev/null || date +%s)
        rm -f "$paused_file"
        if [ -r "$meta" ]; then
          IFS=$'\t' read -r started_at source out < "$meta" || true
          now=$(date +%s)
          delta=$((now - paused_at))
          [ "$delta" -gt 0 ] || delta=0
          printf '%s\t%s\t%s\n' "$((started_at + delta))" "''${source:-screen}" "''${out:-}" > "$meta"
        fi
        signal_waybar
        "$notify" -a "Screen Recorder" "Recording resumed"
      else
        date +%s > "$paused_file"
        signal_waybar
        "$notify" -a "Screen Recorder" "Recording paused"
      fi
    }

    print_status() {
      if ! is_running; then
        rm -f "$meta" "$paused_file"
        printf '{"text":"","class":"idle"}\n'
        exit 0
      fi

      started_at=$(date +%s)
      source="screen"
      if [ -r "$meta" ]; then
        IFS=$'\t' read -r started_at source _out < "$meta" || true
      fi

      if [ -f "$paused_file" ]; then
        paused_at=$(cat "$paused_file" 2>/dev/null || date +%s)
        elapsed=$(fmt_elapsed $((paused_at - started_at)))
        printf '{"text":"󰏤 %s","tooltip":"Recording paused (%s)\\nLeft-click: stop · Right-click: resume","class":"paused"}\n' \
          "$elapsed" "$source"
      else
        now=$(date +%s)
        elapsed=$(fmt_elapsed $((now - started_at)))
        printf '{"text":"󰑋 %s","tooltip":"Recording %s (%s)\\nLeft-click: stop · Right-click: pause","class":"recording"}\n' \
          "$elapsed" "$source" "$elapsed"
      fi
    }

    case "''${1:-toggle}" in
      start)  shift; start_recording "$@" ;;
      stop)   stop_recording ;;
      pause)  toggle_pause ;;
      status) print_status ;;
      toggle)
        shift || true
        if is_running; then
          stop_recording
        else
          start_recording "$@"
        fi
        ;;
      *)
        echo "Usage: screenrecord {start [focused|portal|<output>] [desktop|both|none]|stop|pause|toggle [target] [audio]|status}" >&2
        exit 1
        ;;
    esac
  '';

  # Helper to convert a window-rule attrset with a `matches` list into KDL _children
  mkWindowRule = {
    matches ? [],
    ...
  } @ args: {
    window-rule =
      (builtins.removeAttrs args ["matches"])
      // lib.optionalAttrs (matches != []) {
        _children = map (m: {match._props = m;}) matches;
      };
  };

  # Generate Mod+1..0 (focus) and Mod+Shift+1..0 (move) workspace bindings
  workspaceBinds = let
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
            _props.hotkey-overlay-title =
              if n == 1
              then "Focus workspace 1. Equivalent bindings for other workspaces."
              else null;
            focus-workspace = n;
          };
        })
        nums)
      ++ (map (n: {
          name = "Mod+Shift+${keyFor n}";
          value = {
            _props.hotkey-overlay-title =
              if n == 1
              then "Move current window to workspace 1. Equivalent bindings for other workspaces."
              else null;
            move-window-to-workspace = n;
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

    home.packages = lib.optional hasGsr screenrecord;

    homemodules.impermanence.directories = [
      ".config/dconf" # For gnome-control-center (global shortcuts)
    ];

    wayland.windowManager.niri = {
      enable = true;
      # Validate generated config.kdl against the system's niri package
      package = nixosConfig.programs.niri.package;
      # Systemd units and portals are managed at the NixOS level (programs.niri + systemmodules.desktopportal)
      systemd.enable = false;
      portalPackage = null;

      settings = {
        input = {
          focus-follows-mouse._props.max-scroll-amount = "10%"; # Skip partial windows that would scroll the viewport on focus

          keyboard.xkb = {
            inherit (niri.keyboard) layout variant options;
          };

          touchpad = {
            click-method = "clickfinger";
            tap = {};
            drag = true;
            dwt = {};
            natural-scroll = {};
            scroll-method = "two-finger";
          };
        };

        hotkey-overlay = {
          hide-not-bound = {};
          skip-at-startup = {};
        };

        prefer-no-csd = {}; # Disable client-side decorations (e.g. window titlebars)

        cursor = {
          hide-when-typing = {};
          xcursor-theme = color.cursor;
          xcursor-size = color.cursorSize;
        };

        layout = {
          # Let the overview backdrop (wallpaper) show through workspaces
          background-color = "transparent";

          # This border is drawn INSIDE the window
          border = {
            on = {};
            width = niri.borderWidth;
            active-color = color.hex.accent;
            inactive-color = color.hex.base;
          };

          # This border is drawn OUTSIDE of the focused window
          focus-ring.off = {};

          # Hint where a dragged window will be inserted
          insert-hint = {
            on = {};
            color = color.hex.accentDim;
          };

          always-center-single-column = {};

          # Heights cycled by Mod+Comma (same idea as the default 50%/100%
          # column widths, but vertical)
          preset-window-heights._children = [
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
            on = {};
            draw-behind-window = true;
          };
        };

        overview.workspace-shadow.off = {};

        debug.honor-xdg-activation-with-invalid-serial = {}; # Allows notification actions and window activation from SwayNC.

        _children =
          niri.autostart
          ++ niri.extraAutostart
          ++ (lib.mapAttrsToList (name: cfg: {workspace = cfg // {_args = [name];};}) niri.workspaces)
          ++ (lib.mapAttrsToList (name: cfg: {output = cfg // {_args = [name];};}) niri.outputs)
          ++ (map mkWindowRule (
            [
              # Rules for all windows
              {
                default-column-width.proportion = 0.5;
                default-window-height.proportion = 1.0;
                variable-refresh-rate = "fullscreen-only";

                # Rounded corners
                clip-to-geometry = true;
                geometry-corner-radius = [
                  niri.cornerRadius
                  niri.cornerRadius
                  niri.cornerRadius
                  niri.cornerRadius
                ];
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
            ++ niri.extraWindowRules
          ))
          ++ [
            {
              layer-rule = {
                # Waybar rounded corners background clipping fix
                _children = [{match._props.namespace = "waybar";}];
                opacity = 0.99;
                shadow = {
                  on = {};
                  draw-behind-window = true;
                };
                background-effect.blur = true;
              };
            }
            {
              layer-rule = {
                # Place awww's wallpaper layer in the overview backdrop (stationary across workspaces)
                _children = [{match._props.namespace = "^awww-daemon$";}];
                place-within-backdrop = true;
              };
            }
          ];

        binds = let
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
          recordMenu = mylib.rofi.mkMenu {
            prompt = "Record";
            layers = [
              {
                "󰑋  Focused Screen (Desktop Audio)" = "${screenrecord}/bin/screenrecord start focused desktop";
                "󰑋  Focused Screen (Desktop + Mic)" = "${screenrecord}/bin/screenrecord start focused both";
                "󰑋  Focused Screen (No Audio)" = "${screenrecord}/bin/screenrecord start focused none";
                "󰍹  Pick Window / Screen (Desktop Audio)" = "${screenrecord}/bin/screenrecord start portal desktop";
                "󰍹  Pick Window / Screen (Desktop + Mic)" = "${screenrecord}/bin/screenrecord start portal both";
                "󰍹  Pick Window / Screen (No Audio)" = "${screenrecord}/bin/screenrecord start portal none";
                "󰏤  Pause / Resume Recording" = "${screenrecord}/bin/screenrecord pause";
                "󰓛  Stop Recording" = "${screenrecord}/bin/screenrecord stop";
              }
            ];
            prompts = ["Execute Screen Recording Action"];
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
              ({
                  "  Control Session" = "${sessionMenu}/bin/rofi-menu-Session";
                  "󰸉  Change Wallpaper" = "${wallpaperMenu}/bin/rofi-menu-Wallpaper";
                  "󰋗  View Keybindings" = "niri msg action show-hotkey-overlay";
                  "  Open Lecture Material" = "${lecturesMenu}/bin/rofi-menu-Lecture";
                  "󰹑  Screenshot" = "${screenshotMenu}/bin/rofi-menu-Screenshot";
                  "  Color Picker" = "hyprpicker --autocopy";
                  "󰣀  SSH" = "${sshMenu}/bin/rofi-menu-SSH";
                  "  Open Project" = "${projectMenu}/bin/rofi-menu-Project";
                }
                // lib.optionalAttrs hasGsr {
                  "󰑋  Screen Record" = "${recordMenu}/bin/rofi-menu-Record";
                })
            ];
            prompts = ["Select Action"];
            rofiCmd = "walker -d";
          };
        in
          {
            # DMenu
            "Mod+Shift+A" = {
              _props.hotkey-overlay-title = "Toggle the launcher.";
              spawn = ["walker" "-m" "providerlist"];
            };
            "Mod+A" = {
              _props.hotkey-overlay-title = "Toggle the application launcher.";
              spawn = ["walker" "-m" "desktopapplications"];
            };
            "Mod+C" = {
              _props.hotkey-overlay-title = "Show clipboard history.";
              spawn = ["walker" "-m" "clipboard"];
            };
            "Mod+Escape" = {
              _props.hotkey-overlay-title = "Toggle the session menu.";
              spawn = ["${sessionMenu}/bin/rofi-menu-Session"];
            };
            "Mod+Ctrl+L" = {
              _props.hotkey-overlay-title = "Lock the session.";
              spawn = ["loginctl" "lock-session"];
            };
            "Mod+W" = {
              _props.hotkey-overlay-title = "Open wallpaper menu.";
              spawn = ["${wallpaperMenu}/bin/rofi-menu-Wallpaper"];
            };
            "Mod+D" = {
              _props.hotkey-overlay-title = "Open global menu.";
              spawn = ["${globalMenu}/bin/rofi-menu-Global"];
            };

            # Applications
            "Mod+Ctrl+W" = {
              _props.hotkey-overlay-title = "Open waypaper.";
              spawn = ["waypaper"];
            };
            "Mod+Shift+W" = {
              _props.hotkey-overlay-title = "Select random wallpaper.";
              spawn = ["waypaper" "--random"];
            };
            "Mod+T" = {
              _props.hotkey-overlay-title = "Spawn Kitty.";
              spawn = ["kitty"];
            };
            "Mod+E" = {
              _props.hotkey-overlay-title = "Spawn Yazi.";
              spawn = ["kitty" "--title=Yazi" "yazi"];
            };
            "Mod+B" = {
              _props.hotkey-overlay-title = "Spawn Btop.";
              spawn = ["kitty" "--title=Btop" "btop"];
            };
            "Mod+R" = {
              _props.hotkey-overlay-title = "Spawn Rmpc.";
              spawn = ["kitty" "--title=Rmpc" "rmpc"];
            };
            "Mod+N" = {
              _props.hotkey-overlay-title = "Spawn Neovide.";
              spawn = ["neovide"];
            };
            "Mod+Ctrl+N" = {
              _props.hotkey-overlay-title = "Call Navi for help.";
              spawn = ["kitty" "--title=Navi" "navi"];
            };
            "Mod+Shift+N" = {
              _props.hotkey-overlay-title = "Edit the Navi cheats.";
              spawn = ["neovide" "${config.paths.dotfiles}/navi/christoph.cheat"];
            };
            "Mod+Shift+F" = {
              _props.hotkey-overlay-title = "Edit the NixFlake.";
              spawn = ["neovide" "${config.paths.nixflake}/flake.nix"];
            };

            # Screenshots
            "Mod+S" = {
              _props.hotkey-overlay-title = "Screenshot menu.";
              spawn = ["${screenshotMenu}/bin/rofi-menu-Screenshot"];
            };
            "Mod+Ctrl+S" = {
              _props.hotkey-overlay-title = "Take a screenshot of the current screen.";
              screenshot-screen._props = {
                write-to-disk = true;
                show-pointer = false;
              };
            };
            "Mod+Shift+S" = {
              _props.hotkey-overlay-title = "Take a screenshot of a region.";
              screenshot._props.show-pointer = false;
            };

            # Niri
            "Mod+Shift+Slash" = {
              _props.hotkey-overlay-title = null;
              show-hotkey-overlay = {};
            };

            # Audio
            "XF86AudioRaiseVolume" = {
              _props.hotkey-overlay-title = null;
              spawn = ["wpctl" "set-volume" "-l" "1.5" "@DEFAULT_AUDIO_SINK@" "5%+"];
            };
            "XF86AudioLowerVolume" = {
              _props.hotkey-overlay-title = null;
              spawn = ["wpctl" "set-volume" "-l" "1.5" "@DEFAULT_AUDIO_SINK@" "5%-"];
            };
            "XF86AudioPlay" = {
              _props.hotkey-overlay-title = null;
              spawn = ["playerctl" "play-pause"];
            };
            "XF86AudioPrev" = {
              _props.hotkey-overlay-title = null;
              spawn = ["playerctl" "previous"];
            };
            "XF86AudioNext" = {
              _props.hotkey-overlay-title = null;
              spawn = ["playerctl" "next"];
            };

            # Niri windows
            "Mod+Q" = {
              _props.hotkey-overlay-title = "Close the current window.";
              close-window = {};
            };
            "Mod+F" = {
              _props.hotkey-overlay-title = "Toggle between fullscreen and tiled window.";
              fullscreen-window = {};
            };
            "Mod+Equal" = {
              _props.hotkey-overlay-title = "Increase column width";
              set-column-width = "+10%";
            };
            "Mod+Minus" = {
              _props.hotkey-overlay-title = "Decrease column width";
              set-column-width = "-10%";
            };
            "Mod+Shift+Equal" = {
              _props.hotkey-overlay-title = "Increase column height";
              set-window-height = "+10%";
            };
            "Mod+Shift+Minus" = {
              _props.hotkey-overlay-title = "Decrease column height";
              set-window-height = "-10%";
            };
            "Mod+Shift+M" = {
              _props.hotkey-overlay-title = "Set column width to 50%";
              set-column-width = "50%";
            };
            "Mod+M" = {
              _props.hotkey-overlay-title = "Maximize column.";
              maximize-column = {};
            };
            "Mod+Comma" = {
              _props.hotkey-overlay-title = "Toggle column height between 50% and 100%.";
              switch-preset-window-height = {};
            };
            "Mod+Shift+Comma" = {
              _props.hotkey-overlay-title = "Set column height to 100%.";
              set-window-height = "100%";
            };
            "Mod+V" = {
              _props.hotkey-overlay-title = "Toggle between floating and tiled window.";
              toggle-window-floating = {};
            };
            "Mod+O" = {
              _props.hotkey-overlay-title = "Toggle overlay.";
              toggle-overview = {};
            };
            "Mod+P" = {
              _props.hotkey-overlay-title = "Toggle follow-mode (pin window across workspaces).";
              spawn = ["nirius" "toggle-follow-mode"];
            };
            "Mod+U" = {
              _props.hotkey-overlay-title = "Show or hide scratchpad window.";
              spawn = ["nirius" "scratchpad-show"];
            };
            "Mod+Shift+U" = {
              _props.hotkey-overlay-title = "Toggle window in/out of scratchpad.";
              spawn = ["nirius" "scratchpad-toggle"];
            };
            "Mod+I" = {
              _props.hotkey-overlay-title = "Focus marked window.";
              spawn = ["nirius" "focus-marked"];
            };
            "Mod+Shift+I" = {
              _props.hotkey-overlay-title = "Mark or unmark focused window.";
              spawn = ["nirius" "toggle-mark"];
            };
            "Mod+H" = {
              _props.hotkey-overlay-title = "Focus column on the left. Equivalent bindings for other directions.";
              focus-column-or-monitor-left = {};
            };
            "Mod+J" = {
              _props.hotkey-overlay-title = null;
              focus-window-or-workspace-down = {};
            };
            "Mod+K" = {
              _props.hotkey-overlay-title = null;
              focus-window-or-workspace-up = {};
            };
            "Mod+L" = {
              _props.hotkey-overlay-title = null;
              focus-column-or-monitor-right = {};
            };
            "Mod+WheelScrollUp" = {
              _props.hotkey-overlay-title = "Focus column on the left. Equivalent binding for other direction.";
              focus-column-left = {};
            };
            "Mod+WheelScrollDown" = {
              _props.hotkey-overlay-title = null;
              focus-column-right = {};
            };
            "Mod+Shift+WheelScrollUp" = {
              _props.hotkey-overlay-title = "Focus previous workspace. Equivalent binding for other direction.";
              focus-workspace-up = {};
            };
            "Mod+Shift+WheelScrollDown" = {
              _props.hotkey-overlay-title = null;
              focus-workspace-down = {};
            };
            "Mod+Shift+H" = {
              _props.hotkey-overlay-title = "Consume the window from the left into this column, or expel this window into a column on the left.";
              consume-or-expel-window-left = {};
            };
            "Mod+Shift+J" = {
              _props.hotkey-overlay-title = null;
              move-window-down = {};
            };
            "Mod+Shift+K" = {
              _props.hotkey-overlay-title = null;
              move-window-up = {};
            };
            "Mod+Shift+L" = {
              _props.hotkey-overlay-title = null;
              consume-or-expel-window-right = {};
            };
          }
          // lib.optionalAttrs hasGsr {
            # Screen recording
            "Mod+Shift+R" = {
              _props.hotkey-overlay-title = "Toggle screen recording (focused screen + desktop audio).";
              spawn = ["${screenrecord}/bin/screenrecord" "toggle" "focused" "desktop"];
            };
            "Mod+Ctrl+R" = {
              _props.hotkey-overlay-title = "Screen recording menu.";
              spawn = ["${recordMenu}/bin/rofi-menu-Record"];
            };
          }
          // workspaceBinds
          // niri.extraBinds;
      };
    };
  };
}
