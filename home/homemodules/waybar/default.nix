{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) color waybar;
  hasGsr = nixosConfig.programs.gpu-screen-recorder.enable;
in {
  options.homemodules.waybar = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf waybar.enable {
    assertions = [
      {
        assertion =
          waybar.mprisMonitors == null
          || lib.all (m: builtins.elem m waybar.monitors) waybar.mprisMonitors;
        message = "homemodules.waybar.mprisMonitors must be a subset of homemodules.waybar.monitors";
      }
    ];

    programs.waybar = {
      enable = true;
      systemd.enable = true;

      settings = let
        baseBar = {
          layer = "top";
          position = "top";
          height = 36;
          spacing = 0;
          margin = "10px 10px 0px 10px";

          modules-left = ["custom/launcher" "niri/workspaces" "niri/window"];
          modules-right =
            lib.optional waybar.showSystemdFailed "systemd-failed-units"
            ++ lib.optional hasGsr "custom/screenrecord"
            ++ lib.optional config.services.wlsunset.enable "custom/wlsunset"
            ++ ["privacy" "pulseaudio" "network" "disk" "custom/cpu"]
            ++ lib.optional waybar.showGpu "custom/gpu"
            ++ ["memory"]
            ++ lib.optional waybar.showBattery "battery"
            ++ ["clock"]
            ++ lib.optional config.services.swaync.enable "custom/notification"
            ++ ["tray"];

          "custom/launcher" = {
            format = "<span></span>";
            interval = "once";
            on-click = "walker -m desktopapplications";
          };

          systemd-failed-units = {
            hide-on-ok = true;
            format = " {nr_failed}";
            format-ok = "✔️";
            system = true;
            user = true;
          };

          "niri/workspaces" = {
            all-outputs = false;
            format = "{icon}";
            format-icons = {
              default = "";
              focused = "";
              active = "";
            };
          };

          "niri/window" = {
            format = "{title}";
            separate-outputs = false;
            icon = true;
            icon-size = 22;
          };

          mpris = {
            format = "<span>󰎇</span> {dynamic}";
            format-paused = "<span>{status_icon}</span> <i>{dynamic}</i>";
            dynamic-order = ["artist" "title"];
            status-icons = {
              paused = "󰏤";
            };
          };

          privacy = {
            icon-spacing = 4;
            icon-size = 16;
            transition-duration = 250;
            modules = [
              {
                type = "screenshare";
                tooltip = true;
                tooltip-icon-size = 24;
              }
              {
                type = "audio-in";
                tooltip = true;
                tooltip-icon-size = 24;
              }
            ];
            ignore-monitor = true;
          };

          pulseaudio = {
            format = "<span>󰕾</span> {volume}%";
            format-muted = "<span>󰝟</span> ";
            on-click = "kitty --title=WireMix wiremix";
          };

          network =
            {
              format = "<span>󰌀</span> {ipaddr}";
              format-wifi = "<span>󰌀</span> {essid} {signalStrength}%";
              format-ethernet = "<span>󰌀</span> {ipaddr}";
              format-disconnected = "<span></span> ";
              tooltip = true;
              tooltip-format = "{ifname}: {ipaddr}/{cidr}\n↓ {bandwidthDownBytes}  ↑ {bandwidthUpBytes}";
            }
            // lib.optionalAttrs (waybar.networkInterface != null) {
              interface = waybar.networkInterface;
            };

          disk = {
            interval = 5;
            format = "<span>󰋊</span> {percentage_used}%";
            on-click = "kitty --hold --title=Duf duf --hide-mp '/var/*,/etc/*,/usr/*,${config.home.homeDirectory}/.*' -width 120";
          };

          # Waybar's cpu module cannot show a temperature, so this mirrors custom/gpu
          "custom/cpu" = let
            cpuScript = pkgs.writeShellScript "waybar-cpu" ''
              set -eu

              state="''${XDG_RUNTIME_DIR:-/tmp}/waybar-cpu.stat"

              # cpu user nice system idle iowait irq softirq steal guest guest_nice
              read -r _cpu u n s i w irq sirq st _rest < /proc/stat
              total=$((u + n + s + i + w + irq + sirq + st))
              busy=$((total - i - w))

              prev_total=0
              prev_busy=0
              if [ -r "$state" ]; then
                read -r prev_total prev_busy < "$state" || true
              fi
              echo "$total $busy" > "$state"

              delta=$((total - prev_total))
              delta_busy=$((busy - prev_busy))
              if [ "$prev_total" -eq 0 ]; then
                # First sample after a (re)start, fall back to "since boot"
                usage=$((busy * 100 / total))
              elif [ "$delta" -gt 0 ]; then
                usage=$((delta_busy * 100 / delta))
              else
                usage=0
              fi
              [ "$usage" -le 100 ] || usage=100
              [ "$usage" -ge 0 ] || usage=0

              # Package temperature
              temp=""
              for name in /sys/class/hwmon/hwmon*/name; do
                read -r hwmon < "$name" || continue
                case "$hwmon" in
                  k10temp | zenpower | coretemp | cpu_thermal) ;;
                  *) continue ;;
                esac
                if read -r milli < "''${name%name}temp1_input"; then
                  temp=$((milli / 1000))
                fi
                break
              done

              read -r load1 load5 load15 _rest < /proc/loadavg

              freq=$(
                cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null |
                  ${pkgs.gawk}/bin/awk '{ sum += $1; n++ } END { if (n) printf "%.2f", sum / n / 1000000 }'
              ) || freq=""
              [ -n "$freq" ] || freq="n/a"

              # JSON needs escaped newlines in the tooltip
              nl='\n'
              temp_text=""
              temp_tooltip=""
              if [ -n "$temp" ]; then
                temp_text=" $temp°C"
                temp_tooltip="Temp:   $temp°C$nl"
              fi

              class=""
              if [ "$usage" -ge 85 ]; then
                class="critical"
              fi

              printf '{"text":"%s%%%s","tooltip":"Usage:  %s%%%s%sLoad:   %s / %s / %s%sFreq:   %s GHz","class":"%s"}\n' \
                "$usage" "$temp_text" "$usage" "$nl" "$temp_tooltip" \
                "$load1" "$load5" "$load15" "$nl" "$freq" "$class"
            '';
          in {
            exec = cpuScript;
            return-type = "json";
            interval = 1;
            format = "<span></span> {text}";
            on-click = "kitty --title=Btop btop";
          };

          memory = {
            interval = 1;
            # states = {
            #   "critical" = 85;
            # };
            format = "<span></span> {percentage}%";
            # format-critical = "<span color='#${color.hex.red}'><span></span> {percentage}%</span>";
            on-click = "kitty --title=Btop btop";
            tooltip = true;
            tooltip-format = "RAM:  {used}GiB / {total}GiB\nSwap: {swapUsed}GiB / {swapTotal}GiB";
          };

          battery = {
            states = {
              warning = 30;
              critical = 15;
            };
            format = "<span>{icon}</span> {capacity}%";
            format-charging = "<span>󰂄</span> {capacity}%";
            format-plugged = "<span>󰚥</span> {capacity}%";
            format-icons = ["󰁺" "󰁼" "󰁾" "󰂀" "󰁹"];
          };

          clock = {
            format = "<span>󰥔</span> {:%H:%M}";
            timezone = waybar.timezone;
            tooltip-format = "<tt><small>{calendar}</small></tt>";
            calendar = {
              mode = "month";
              weeks-pos = "right";
              mode-mon-col = 3;
              on-scroll = -1;
              format = {
                months = "<span color='#${color.hex.peach}'><b>{}</b></span>";
                days = "<span color='#${color.hex.flamingo}'><b>{}</b></span>";
                weeks = "<span color='#${color.hex.teal}'><b>W{}</b></span>";
                weekdays = "<span color='#${color.hex.lavender}'><b>{}</b></span>";
                today = "<span color='#${color.hex.accent}'><b><u>{}</u></b></span>";
              };
            };
            actions = {
              on-click-right = "mode";
              on-scroll-up = "shift_up";
              on-scroll-down = "shift_down";
            };
          };

          "custom/screenrecord" = {
            exec = "screenrecord status";
            on-click = "screenrecord stop";
            on-click-right = "screenrecord pause";
            return-type = "json";
            interval = 1;
            signal = 9;
          };

          # Toggles wlsunset via SIGUSR1 (ring: 0=auto -> 1=high/off -> 2=low/on -> 0)
          "custom/wlsunset" = let
            sunset =
              if config.services.wlsunset.sunset != null
              then config.services.wlsunset.sunset
              else "22:00";
            sunrise =
              if config.services.wlsunset.sunrise != null
              then config.services.wlsunset.sunrise
              else "07:00";
            dayTemp = toString config.services.wlsunset.temperature.day;
            nightTemp = toString config.services.wlsunset.temperature.night;
            wlsunsetCtrl = pkgs.writeShellScript "waybar-wlsunset" ''
              set -eu

              state_file="''${XDG_RUNTIME_DIR:-/tmp}/waybar-wlsunset.state"
              pid=$(${pkgs.procps}/bin/pgrep -x -u "$(id -u)" wlsunset | head -n1 || true)

              if [ -z "$pid" ]; then
                if [ "''${1:-status}" = "status" ]; then
                  printf '{"text":"󰖨","tooltip":"wlsunset not running","class":"off"}\n'
                fi
                exit 0
              fi

              # State is tied to the running wlsunset PID (resets to 0=auto on restart)
              mode=0
              if [ -r "$state_file" ]; then
                read -r saved_pid saved_mode < "$state_file" || true
                if [ "''${saved_pid:-}" = "$pid" ]; then
                  mode="''${saved_mode:-0}"
                fi
              fi

              is_night() {
                now=$(date +%H%M)
                s_start=${lib.replaceStrings [":"] [""] (if sunset != null then sunset else "22:00")}
                s_end=${lib.replaceStrings [":"] [""] (if sunrise != null then sunrise else "07:00")}
                if [ "$s_start" -gt "$s_end" ]; then
                  [ "$now" -ge "$s_start" ] || [ "$now" -lt "$s_end" ]
                else
                  [ "$now" -ge "$s_start" ] && [ "$now" -lt "$s_end" ]
                fi
              }

              advance_to() {
                target=$1
                steps=$(( (target - mode + 3) % 3 ))
                i=0
                while [ "$i" -lt "$steps" ]; do
                  kill -USR1 "$pid"
                  i=$((i + 1))
                  [ "$i" -lt "$steps" ] && sleep 0.05
                done
                mode=$target
                printf '%s %s\n' "$pid" "$mode" > "$state_file"
                ${pkgs.procps}/bin/pkill -RTMIN+8 waybar || true
              }

              case "''${1:-status}" in
                toggle)
                  # Currently warm -> force off (1); currently cool -> force on (2)
                  if [ "$mode" -eq 2 ] || { [ "$mode" -eq 0 ] && is_night; }; then
                    advance_to 1
                  else
                    advance_to 2
                  fi
                  ;;
                auto)
                  advance_to 0
                  ;;
                status)
                  case "$mode" in
                    1)
                      printf '{"text":"󰖨","tooltip":"Night light: Off (${dayTemp}K)\\nLeft-click: on · Right-click: auto (${sunset}–${sunrise})","class":"off"}\n'
                      ;;
                    2)
                      printf '{"text":"󰖨","tooltip":"Night light: On (${nightTemp}K)\\nLeft-click: off · Right-click: auto (${sunset}–${sunrise})","class":"on"}\n'
                      ;;
                    *)
                      if is_night; then
                        printf '{"text":"󰖨","tooltip":"Night light: Auto (${nightTemp}K, ${sunset}–${sunrise})\\nLeft-click: off · Right-click: auto","class":"on"}\n'
                      else
                        printf '{"text":"󰖨","tooltip":"Night light: Auto (${dayTemp}K, ${sunset}–${sunrise})\\nLeft-click: on · Right-click: auto","class":"auto"}\n'
                      fi
                      ;;
                  esac
                  ;;
              esac
            '';
          in {
            exec = "${wlsunsetCtrl} status";
            on-click = "${wlsunsetCtrl} toggle";
            on-click-right = "${wlsunsetCtrl} auto";
            return-type = "json";
            interval = 60;
            signal = 8;
          };

          "custom/notification" = let
            swayncClient = lib.getExe' config.services.swaync.package "swaync-client";
          in {
            tooltip = true;
            format = "<span>{icon}</span> {text}";
            format-icons = {
              notification = "󰂚";
              none = "󰂚";
              dnd-notification = "󰂛";
              dnd-none = "󰂛";
              inhibited-notification = "󰂚";
              inhibited-none = "󰂚";
              dnd-inhibited-notification = "󰂛";
              dnd-inhibited-none = "󰂛";
            };
            return-type = "json";
            exec = "${swayncClient} -swb";
            on-click = "sleep 0.1 && ${swayncClient} -t -sw";
            on-click-right = "sleep 0.1 && ${swayncClient} -d -sw";
            escape = true;
          };

          tray = {
            icon-size = 22;
            show-passive-items = true;
            spacing = 5;
          };

          # Defined for every host (like the niri/hyprland modules), but only
          # added to modules-right on nixinator.
          "custom/gpu" = let
            gpuScript = pkgs.writeShellScript "waybar-gpu" ''
              nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total \
                --format=csv,noheader,nounits -i 0 2>/dev/null |
              ${pkgs.gawk}/bin/awk -F', *' '
                {
                  printf "{\"text\":\"󰢮 %s%% %s°C\",\"tooltip\":\"GPU %s%% · %s°C\\nVRAM %s / %s MiB\"}\n", $1, $2, $1, $2, $3, $4
                }
                END {
                  if (NR == 0) printf "{\"text\":\"󰢮 n/a\"}\n"
                }
              '
            '';
          in {
            exec = gpuScript;
            return-type = "json";
            interval = 5;
            on-click = "kitty --title=Btop btop";
          };
        };

        mprisOutputs =
          if waybar.mprisMonitors == null
          then waybar.monitors
          else lib.filter (m: builtins.elem m waybar.mprisMonitors) waybar.monitors;

        compactOutputs =
          if waybar.mprisMonitors == null
          then []
          else lib.filter (m: !(builtins.elem m waybar.mprisMonitors)) waybar.monitors;
      in
        lib.optionalAttrs (mprisOutputs != []) {
          mainBar =
            baseBar
            // {
              output = mprisOutputs;
              fixed-center = true;
              modules-center = ["mpris"];
            };
        }
        // lib.optionalAttrs (compactOutputs != []) {
          secondaryBar =
            baseBar
            // {
              output = compactOutputs;
            };
        };

      style = let
        border-width = "2px";
        border-radius = "10px";

        # The GPU chip shifts the following chips' colors when enabled
        memoryColor =
          if waybar.showGpu
          then color.hex.sky
          else color.hex.teal;
        clockColor =
          if waybar.showGpu
          then color.hex.sapphire
          else color.hex.sky;

        # Styles for optional widgets
        optionalCss = ''
          ${lib.optionalString waybar.showGpu ''
            #custom-gpu {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.teal};
            }
          ''}
          ${lib.optionalString waybar.showSystemdFailed ''
            #systemd-failed-units {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.red};
            }
          ''}
          ${lib.optionalString waybar.showBattery ''
            #battery {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.sapphire};
            }
            #battery.warning  {background-color: #${color.hex.peach};}
            #battery.critical {background-color: #${color.hex.red};}
          ''}
          ${lib.optionalString hasGsr ''
            #custom-screenrecord {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.red};
            }
            #custom-screenrecord.paused {
              background-color: #${color.hex.peach};
            }
          ''}
          ${lib.optionalString config.services.wlsunset.enable ''
            #custom-wlsunset {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.lavender};
            }
            #custom-wlsunset.on {
              background-color: #${color.hex.peach};
              color: #${color.hex.mantle};
            }
            #custom-wlsunset.off {
              background-color: #${color.hex.surface0};
              color: #${color.hex.overlay1};
            }
          ''}
          ${lib.optionalString config.services.swaync.enable ''
            #custom-notification {
              color: #${color.hex.mantle};
              font-weight: bold;
              padding: 0px 10px 0px 10px;
              margin: 8px 5px 8px 5px;
              border-radius: ${border-radius};
              background-color: #${color.hex.lavender};
            }
            #custom-notification.notification,
            #custom-notification.inhibited-notification {
              background-color: #${color.hex.peach};
              color: #${color.hex.mantle};
            }
            #custom-notification.dnd-none,
            #custom-notification.dnd-notification,
            #custom-notification.dnd-inhibited-none,
            #custom-notification.dnd-inhibited-notification {
              background-color: #${color.hex.surface0};
              color: #${color.hex.overlay1};
            }
          ''}
        '';
      in ''
        /* Order is Top-Right-Bottom-Left for combined properties */
        * {
          font-family: ${color.font};
        }

        window#waybar {
          border-style: solid;
          border-width: ${border-width};
          border-radius: ${border-radius};
          border-color: #${color.hex.accent};
          background-color: rgba(${color.rgbS.mantle}, 0.7);
        }

        tooltip {
          color: #${color.hex.text};
          font-weight: normal;
          border-style: solid;
          border-width: ${border-width};
          border-radius: ${border-radius};
          border-color: #${color.hex.accent};
          background-color: rgba(${color.rgbS.mantle}, 1.0);
        }

        /* Background colors */
        #custom-launcher           {background-color: #${color.hex.accent};}
        #workspaces button         {background-color: #${color.hex.blue};}
        #workspaces button.empty   {background-color: #${color.hex.lavender};}
        #workspaces button.active  {background-color: #${color.hex.green};}
        #workspaces button.urgent  {background-color: #${color.hex.red};}
        #window                    {background-color: #${color.hex.maroon};}

        #mpris                     {background-color: #${color.hex.accent};}

        #privacy                   {background-color: #${color.hex.red};}
        #pulseaudio                {background-color: #${color.hex.maroon};}
        #network                   {background-color: #${color.hex.peach};}
        #disk                      {background-color: #${color.hex.yellow};}
        #custom-cpu                {background-color: #${color.hex.green};}
        #custom-cpu.critical       {color: #${color.hex.red};}
        #memory                    {background-color: #${memoryColor};}
        #clock                     {background-color: #${clockColor};}
        #tray                      {background-color: #${color.hex.accent};}

        /* Square Widgets */
        #custom-launcher,
        #mpris,
        #tray {
          color: #${color.hex.mantle};
          font-weight: bold;
          padding: 0px 10px 0px 10px;
          border-radius: ${border-radius};
        }

        /* Workspaces */
        #workspaces button {
          color: #${color.hex.mantle};
          font-weight: bold;
          min-width: 0px;
          padding: 0px 8px 0px 8px;
          margin: 8px 2px 8px 2px;
          border-radius: ${border-radius};
        }

        /* Rectangle Widgets */
        #user,
        #window,
        #pulseaudio,
        #privacy,
        #network,
        #disk,
        #custom-cpu,
        #memory,
        #clock {
          color: #${color.hex.mantle};
          font-weight: bold;
          padding: 0px 10px 0px 10px;
          margin: 8px 5px 8px 5px;
          border-radius: ${border-radius};
        }

        /* Make window module transparent when no windows present */
        window#waybar.empty #window {
            background-color: transparent;
        }

        /* Alignment of left/right/center elements */

        /* NixOS Icon */
        #custom-launcher {
          font-size: 26px;
          padding: 0px 11px 0px 11px;
          margin: 0px 5px 0px 0px;
        }

        #tray {
          margin: 0px 0px 0px 5px;
        }

        ${optionalCss}
      '';
    };
  };
}
