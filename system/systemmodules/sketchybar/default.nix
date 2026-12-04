{
  config,
  lib,
  mylib,
  pkgs,
  username,
  ...
}: let
  inherit (config.systemmodules) sketchybar paneru;
  color = config.home-manager.users.${username}.homemodules.color;

  labelFont =
    if sketchybar.labelFont != null
    then sketchybar.labelFont
    else color.font;

  # Catppuccin colors in SketchyBar 0xAARRGGBB format (mirroring home/homemodules/waybar)
  c = name: "0xff${color.hex.${name}}";
  barBg = "0xb3${color.hex.mantle}"; # ~70% opacity, mirrors rgba(mantle, 0.7)
  popupBg = "0xe6${color.hex.base}"; # ~90% opacity Catppuccin Base
  fg = c "mantle";

  jq = "${pkgs.jq}/bin/jq";
  awk = "${pkgs.gawk}/bin/awk";
  curl = "${pkgs.curl}/bin/curl";
  kitty = "${pkgs.kitty}/bin/kitty";
  duf = "${pkgs.duf}/bin/duf";
  macmon = "${pkgs.macmon}/bin/macmon";
  switchAudio = "${pkgs.switchaudio-osx}/bin/SwitchAudioSource";
  paneruBin =
    if paneru.enable
    then lib.getExe config.services.paneru.finalPackage
    else "";

  # Widgets that have interactive popups (used for mutual exclusion when opening one)
  popupWidgets =
    ["volume" "network" "battery" "clock"]
    ++ lib.optional sketchybar.weather.enable "weather";

  closeOtherPopups = selfName:
    lib.concatMapStringsSep "\n"
    (p: "sketchybar --set ${p} popup.drawing=off")
    (lib.filter (p: p != selfName) popupWidgets);

  # Shared styling for parent items that host a popup (y_offset=0 keeps a clean
  # visual margin below the 24px pill inside the 36px bar with no cursor dead-zone)
  popupParent = ''
    popup.align=right \
    popup.y_offset=0 \
    popup.blur_radius=${toString sketchybar.blurRadius} \
    popup.background.color=${popupBg} \
    popup.background.corner_radius=${toString sketchybar.cornerRadius} \
    popup.background.border_width=${toString sketchybar.borderWidth} \
    popup.background.border_color=${c "accent"} \
    popup.background.shadow.drawing=on'';

  # Shared styling for rows inside popups (overrides the top-bar pill defaults)
  popupRow = ''
    background.drawing=off \
    background.height=26 \
    icon.color=${c "accent"} \
    icon.font="${sketchybar.iconFont}:Bold:14.0" \
    icon.padding_left=10 \
    icon.padding_right=6 \
    label.color=${c "text"} \
    label.font="${labelFont}:Regular:13.0" \
    label.padding_left=2 \
    label.padding_right=10 \
    padding_left=4 \
    padding_right=4'';

  # Spaces widget: queries Paneru's native macOS Desktops and renders pills 1..9
  # mirroring Waybar's niri/workspaces colors (green=active, blue=occupied, lavender=empty).
  spacesScript = pkgs.writeShellScript "sketchybar-spaces" ''
    set -u
    ${lib.optionalString paneru.enable ''
      state="$(${paneruBin} query state --json 2>/dev/null || true)"
      if [ -n "$state" ]; then
        active_display="$(printf '%s' "$state" | ${jq} -r '.active.display_id // 1')"
        args=()
        for n in 1 2 3 4 5 6 7 8 9; do
          info="$(printf '%s' "$state" | ${jq} -r --argjson disp "$active_display" --argjson n "$n" '
            (.desktops // [] | map(select(.display_id == $disp and .kind == "desktop" and .number == $n)) | .[0]) as $d
            | if $d == null then
                "absent"
              elif $d.active then
                "active"
              else
                (([.virtual_workspaces[]? | select(.native_workspace_id == $d.space_id) | .windows[]?] | length) > 0) as $occ
                | if $occ then "occupied" else "empty" end
              end
          ')"
          case "$info" in
            active)
              args+=(--set "space.$n" drawing=on icon="$n" background.color=${c "green"})
              ;;
            occupied)
              args+=(--set "space.$n" drawing=on icon="$n" background.color=${c "blue"})
              ;;
            empty)
              args+=(--set "space.$n" drawing=on icon="$n" background.color=${c "lavender"})
              ;;
            *)
              args+=(--set "space.$n" drawing=off)
              ;;
          esac
        done
        sketchybar "''${args[@]}"
        exit 0
      fi
    ''}
    sketchybar --set space.1 drawing=on icon="1" background.color=${c "green"}
  '';

  # Active window widget (mirrors Waybar niri/window, maroon pill)
  frontAppScript = pkgs.writeShellScript "sketchybar-front-app" ''
    set -u
    label=""
    ${lib.optionalString paneru.enable ''
      active="$(${paneruBin} query active --json 2>/dev/null || true)"
      if [ -n "$active" ]; then
        app="$(printf '%s' "$active" | ${jq} -r '.focused_app_name // ""')"
        title="$(printf '%s' "$active" | ${jq} -r '.focused_window_title // ""')"
        if [ -n "$title" ] && [ "$title" != "$app" ]; then
          label="$app — $title"
        else
          label="$app"
        fi
      fi
    ''}
    if [ -z "$label" ] && [ -n "''${INFO:-}" ]; then
      label="$INFO"
    fi
    if [ -n "$label" ]; then
      sketchybar --set "$NAME" drawing=on label="$label"
    else
      sketchybar --set "$NAME" drawing=off
    fi
  '';

  # Center media widget (mirrors Waybar mpris, accent pill)
  mediaScript = pkgs.writeShellScript "sketchybar-media" ''
    set -u
    if [ -z "''${INFO:-}" ]; then
      sketchybar --set "$NAME" drawing=off
      exit 0
    fi
    state="$(printf '%s' "$INFO" | ${jq} -r '.state // ""')"
    artist="$(printf '%s' "$INFO" | ${jq} -r '.artist // ""')"
    title="$(printf '%s' "$INFO" | ${jq} -r '.title // ""')"

    if [ -z "$title" ] && [ -z "$artist" ]; then
      sketchybar --set "$NAME" drawing=off
      exit 0
    fi

    if [ -n "$artist" ] && [ -n "$title" ]; then
      text="$artist - $title"
    else
      text="''${title:-$artist}"
    fi

    case "$state" in
      playing)
        sketchybar --set "$NAME" drawing=on icon="󰎇" label="$text"
        ;;
      paused)
        sketchybar --set "$NAME" drawing=on icon="󰏤" label="$text"
        ;;
      *)
        sketchybar --set "$NAME" drawing=off
        ;;
    esac
  '';

  # --- Volume widget + interactive popup (slider, mute toggle, output device picker) ---
  volumeScript = pkgs.writeShellScript "sketchybar-volume" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.exited.global" ]; then
      sketchybar --set "$NAME" popup.drawing=off
      exit 0
    fi

    muted="$(/usr/bin/osascript -e 'output muted of (get volume settings)' 2>/dev/null || echo false)"
    if [ "''${SENDER:-}" = "volume_change" ] && [ -n "''${INFO:-}" ]; then
      vol="$INFO"
    else
      vol="$(/usr/bin/osascript -e 'output volume of (get volume settings)' 2>/dev/null || echo 0)"
    fi
    if [ "$muted" = "true" ] || [ "$vol" = "0" ]; then
      sketchybar --set "$NAME" icon="󰝟" label="" \
                 --set volume.mute icon="󰕾" label="Unmute"
    else
      sketchybar --set "$NAME" icon="󰕾" label="''${vol}%" \
                 --set volume.mute icon="󰝟" label="Mute"
    fi
  '';

  volumeSliderScript = pkgs.writeShellScript "sketchybar-volume-slider" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.clicked" ] && [ -n "''${PERCENTAGE:-}" ]; then
      /usr/bin/osascript -e "set volume output volume $PERCENTAGE"
      sketchybar --trigger volume_change INFO="$PERCENTAGE"
    elif [ "''${SENDER:-}" = "volume_change" ] && [ -n "''${INFO:-}" ]; then
      sketchybar --set "$NAME" slider.percentage="$INFO"
    fi
  '';

  volumeMuteScript = pkgs.writeShellScript "sketchybar-volume-mute" ''
    set -u
    /usr/bin/osascript -e 'set volume output muted (not (output muted of (get volume settings)))'
    vol="$(/usr/bin/osascript -e 'output volume of (get volume settings)' 2>/dev/null || echo 0)"
    sketchybar --trigger volume_change INFO="$vol"
  '';

  volumeSelectDeviceScript = pkgs.writeShellScript "sketchybar-volume-select-device" ''
    set -u
    dev="''${1:-}"
    if [ -n "$dev" ]; then
      ${switchAudio} -t output -s "$dev" >/dev/null 2>&1 || true
      vol="$(/usr/bin/osascript -e 'output volume of (get volume settings)' 2>/dev/null || echo 0)"
      sketchybar --set volume.slider slider.percentage="$vol" \
                 --set volume popup.drawing=off \
                 --trigger volume_change INFO="$vol"
    fi
  '';

  volumePopupPopulateScript = pkgs.writeShellScript "sketchybar-volume-populate" ''
    set -u
    vol="$(/usr/bin/osascript -e 'output volume of (get volume settings)' 2>/dev/null || echo 0)"
    muted="$(/usr/bin/osascript -e 'output muted of (get volume settings)' 2>/dev/null || echo false)"
    if [ "$muted" = "true" ]; then
      mute_icon="󰕾"
      mute_label="Unmute"
    else
      mute_icon="󰝟"
      mute_label="Mute"
    fi

    sketchybar --set volume.slider slider.percentage="$vol" \
               --set volume.mute icon="$mute_icon" label="$mute_label"

    sketchybar --remove '/volume\.device\..*/' >/dev/null 2>&1 || true

    current="$(${switchAudio} -c -t output 2>/dev/null || true)"
    idx=0
    while IFS= read -r dev; do
      [ -z "$dev" ] && continue
      idx=$((idx + 1))
      if [ "$dev" = "$current" ]; then
        icon="󰄬"
        ic="${c "green"}"
        lc="${c "green"}"
      else
        icon="󰓃"
        ic="${c "subtext0"}"
        lc="${c "text"}"
      fi
      # Safely shell-escape device name (handles spaces and apostrophes like AirPods)
      escaped="$(printf '%q' "$dev")"
      sketchybar --add item "volume.device.$idx" popup.volume \
        --set "volume.device.$idx" \
          ${popupRow} \
          icon="$icon" \
          icon.color="$ic" \
          label="$dev" \
          label.color="$lc" \
          click_script="${volumeSelectDeviceScript} $escaped"
    done < <(${switchAudio} -a -t output 2>/dev/null)
  '';

  volumeClickScript = pkgs.writeShellScript "sketchybar-volume-click" ''
    set -u
    # Right-click gives instant mute toggle; left-click opens the device/slider popup
    if [ "''${BUTTON:-}" = "right" ]; then
      exec ${volumeMuteScript}
    fi

    drawing="$(sketchybar --query volume | ${jq} -r '.popup.drawing // "off"')"
    if [ "$drawing" = "on" ]; then
      sketchybar --set volume popup.drawing=off
      exit 0
    fi

    ${closeOtherPopups "volume"}
    ${volumePopupPopulateScript}
    sketchybar --set volume popup.drawing=on
  '';

  # Caffeinate widget (toggles macOS /usr/bin/caffeinate to prevent display & idle sleep)
  caffeinateScript = pkgs.writeShellScript "sketchybar-caffeinate" ''
    set -u
    uid="$(/usr/bin/id -u)"
    if /usr/bin/pgrep -u "$uid" -x caffeinate >/dev/null 2>&1; then
      sketchybar --set "$NAME" icon="󰅶" icon.color=${fg} background.color=${c "flamingo"}
    else
      sketchybar --set "$NAME" icon="󰾪" icon.color=${c "subtext1"} background.color=${c "surface1"}
    fi
  '';

  caffeinateToggleScript = pkgs.writeShellScript "sketchybar-caffeinate-toggle" ''
    set -u
    uid="$(/usr/bin/id -u)"
    if /usr/bin/pgrep -u "$uid" -x caffeinate >/dev/null 2>&1; then
      /usr/bin/pkill -u "$uid" -x caffeinate 2>/dev/null || true
      for _ in 1 2 3 4 5; do
        /usr/bin/pgrep -u "$uid" -x caffeinate >/dev/null 2>&1 || break
        /bin/sleep 0.05
      done
    else
      /usr/bin/nohup /usr/bin/caffeinate -dim </dev/null >/dev/null 2>&1 &
      for _ in 1 2 3 4 5; do
        /usr/bin/pgrep -u "$uid" -x caffeinate >/dev/null 2>&1 && break
        /bin/sleep 0.05
      done
    fi
    sketchybar --trigger caffeinate_change
  '';

  # --- Network widget + popup (interface/SSID, copyable IP, gateway, VPN status) ---
  networkScript = pkgs.writeShellScript "sketchybar-network" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.exited.global" ]; then
      sketchybar --set "$NAME" popup.drawing=off
      exit 0
    fi

    iface="$(/sbin/route -n get default 2>/dev/null | ${awk} '/interface:/ { print $2; exit }')"
    ip=""
    if [ -n "$iface" ]; then
      ip="$(/usr/sbin/ipconfig getifaddr "$iface" 2>/dev/null || true)"
    fi
    if [ -n "$ip" ]; then
      sketchybar --set "$NAME" icon="󰌀" label="$ip" background.color=${c "peach"}
    else
      sketchybar --set "$NAME" icon="" label="" background.color=${c "red"}
    fi
  '';

  networkCopyIpScript = pkgs.writeShellScript "sketchybar-network-copy-ip" ''
    set -u
    iface="$(/sbin/route -n get default 2>/dev/null | ${awk} '/interface:/ { print $2; exit }')"
    ip=""
    if [ -n "$iface" ]; then
      ip="$(/usr/sbin/ipconfig getifaddr "$iface" 2>/dev/null || true)"
    fi
    if [ -n "$ip" ]; then
      printf '%s' "$ip" | /usr/bin/pbcopy
      sketchybar --set network.ip label="Copied $ip"
      /bin/sleep 0.6
    fi
    sketchybar --set network popup.drawing=off
  '';

  networkClickScript = pkgs.writeShellScript "sketchybar-network-click" ''
    set -u
    drawing="$(sketchybar --query network | ${jq} -r '.popup.drawing // "off"')"
    if [ "$drawing" = "on" ]; then
      sketchybar --set network popup.drawing=off
      exit 0
    fi

    ${closeOtherPopups "network"}

    route_info="$(/sbin/route -n get default 2>/dev/null || true)"
    iface="$(printf '%s\n' "$route_info" | ${awk} '/interface:/ { print $2; exit }')"
    gateway="$(printf '%s\n' "$route_info" | ${awk} '/gateway:/ { print $2; exit }')"
    ip=""
    ssid=""
    if [ -n "$iface" ]; then
      ip="$(/usr/sbin/ipconfig getifaddr "$iface" 2>/dev/null || true)"
      ssid="$(/usr/sbin/ipconfig getsummary "$iface" 2>/dev/null | ${awk} -F' : ' '/^[[:space:]]*SSID : / { print $2; exit }')"
      if [ "$ssid" = "<redacted>" ] || [ -z "$ssid" ]; then
        ssid=""
      fi
    fi

    if [ -n "$ssid" ]; then
      iface_label="$ssid ($iface)"
    elif [ -n "$iface" ]; then
      iface_label="Interface: $iface"
    else
      iface_label="Offline"
    fi

    # Detect active VPN via NetworkExtension (scutil --nc) or active utun IPv4 tunnel
    vpn_names="$(/usr/sbin/scutil --nc list 2>/dev/null | ${awk} -F'"' '/\(Connected\)/ { print $2 }' | /usr/bin/paste -sd ', ' -)"
    if [ -n "$vpn_names" ]; then
      vpn_label="VPN: $vpn_names"
      vpn_color="${c "green"}"
    else
      utun="$(/sbin/ifconfig 2>/dev/null | ${awk} '/^utun[0-9]+:/ { dev=$1; sub(/:$/, "", dev) } dev && /inet / && !/127\.0\.0\.1/ { print dev; exit }')"
      if [ -n "$utun" ]; then
        vpn_label="VPN: Active ($utun)"
        vpn_color="${c "green"}"
      else
        vpn_label="VPN: Disconnected"
        vpn_color="${c "subtext0"}"
      fi
    fi

    sketchybar \
      --set network.iface label="$iface_label" \
      --set network.ip label="IP: ''${ip:-none} (click to copy)" \
      --set network.gateway label="Gateway: ''${gateway:-none}" \
      --set network.vpn icon.color="$vpn_color" label="$vpn_label" label.color="$vpn_color" \
      --set network popup.drawing=on
  '';

  # Disk usage widget (mirrors Waybar disk, yellow pill)
  diskScript = pkgs.writeShellScript "sketchybar-disk" ''
    set -u
    pct="$(/bin/df -H /System/Volumes/Data 2>/dev/null | ${awk} 'NR==2 { print $5 }')"
    sketchybar --set "$NAME" icon="󰋊" label="''${pct:-n/a}"
  '';

  # CPU usage widget (mirrors Waybar custom/cpu, green pill -> red >=85%)
  cpuScript = pkgs.writeShellScript "sketchybar-cpu" ''
    set -u
    usage="$(/usr/bin/top -l 1 -n 0 2>/dev/null | ${awk} -F'[,% ]+' '/CPU usage:/ { printf "%d", 100 - $7; exit }')"
    usage="''${usage:-0}"
    bg="${c "green"}"
    if [ "$usage" -ge 85 ]; then
      bg="${c "red"}"
    fi
    sketchybar --set "$NAME" icon="" label="''${usage}%" background.color="$bg"
  '';

  # Memory usage widget (mirrors Waybar memory, teal pill)
  memoryScript = pkgs.writeShellScript "sketchybar-memory" ''
    set -u
    used="$(/usr/bin/memory_pressure 2>/dev/null | ${awk} '/System-wide memory free percentage:/ { gsub(/%/, "", $NF); printf "%d", 100 - $NF; exit }')"
    sketchybar --set "$NAME" icon="" label="''${used:-0}%"
  '';

  # --- Battery widget + popup (time remaining, live watts, health & cycle count) ---
  batteryScript = pkgs.writeShellScript "sketchybar-battery" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.exited.global" ]; then
      sketchybar --set "$NAME" popup.drawing=off
      exit 0
    fi

    info="$(/usr/bin/pmset -g batt 2>/dev/null)"
    pct="$(printf '%s' "$info" | ${awk} -F'[\t;%]' 'NR==2 { gsub(/ /, "", $2); print $2 }')"
    pct="''${pct:-0}"

    bg="${c "sapphire"}"
    if printf '%s' "$info" | /usr/bin/grep -q "AC Power"; then
      if printf '%s' "$info" | /usr/bin/grep -qE "; (charging|finishing charge);"; then
        icon="󰂄"
      else
        icon="󰚥"
      fi
    else
      if [ "$pct" -le 15 ]; then
        icon="󰁺"
        bg="${c "red"}"
      elif [ "$pct" -le 30 ]; then
        icon="󰁼"
        bg="${c "peach"}"
      elif [ "$pct" -le 55 ]; then
        icon="󰁾"
      elif [ "$pct" -le 80 ]; then
        icon="󰂀"
      else
        icon="󰁹"
      fi
    fi
    sketchybar --set "$NAME" icon="$icon" label="''${pct}%" background.color="$bg"
  '';

  batteryClickScript = pkgs.writeShellScript "sketchybar-battery-click" ''
    set -u
    drawing="$(sketchybar --query battery | ${jq} -r '.popup.drawing // "off"')"
    if [ "$drawing" = "on" ]; then
      sketchybar --set battery popup.drawing=off
      exit 0
    fi

    ${closeOtherPopups "battery"}

    pm="$(/usr/bin/pmset -g batt 2>/dev/null || true)"
    state="$(printf '%s\n' "$pm" | ${awk} -F';' 'NR==2 { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2 }')"
    rem="$(printf '%s\n' "$pm" | ${awk} -F';' 'NR==2 { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $3); sub(/ present:.*$/, "", $3); print $3 }')"
    if [ -n "$rem" ] && [ "$rem" != "(no estimate)" ]; then
      status_label="''${state:-Battery} · $rem"
    else
      status_label="''${state:-Battery}"
    fi

    ioreg_out="$(/usr/sbin/ioreg -rn AppleSmartBattery 2>/dev/null || true)"
    volt="$(printf '%s\n' "$ioreg_out" | ${awk} '/"Voltage" = / { print $NF; exit }')"
    amp="$(printf '%s\n' "$ioreg_out" | ${awk} '/"InstantAmperage" = / { print $NF; exit }')"
    cycles="$(printf '%s\n' "$ioreg_out" | ${awk} '/"CycleCount" = / { print $NF; exit }')"
    raw_max="$(printf '%s\n' "$ioreg_out" | ${awk} '/"BatteryData" = / { if (match($0, /"AppleRawMaxCapacity"=([0-9]+)/, m)) print m[1]; exit }')"
    design="$(printf '%s\n' "$ioreg_out" | ${awk} '/"BatteryData" = / { if (match($0, /"DesignCapacity"=([0-9]+)/, m)) print m[1]; exit }')"
    adapter_w="$(printf '%s\n' "$ioreg_out" | ${awk} '/"AdapterDetails" = / { if (match($0, /"Watts"=([0-9]+)/, m)) print m[1]; exit }')"

    power_label="Power: n/a"
    if [ -n "$volt" ] && [ -n "$amp" ]; then
      # InstantAmperage is a signed 64-bit integer printed unsigned by ioreg; use bc for exact math.
      watts_raw="$(printf 'scale=2; a=%s; if (a > 9223372036854775807) a = a - 18446744073709551616; (a * %s) / 1000000\n' "$amp" "$volt" | /usr/bin/bc)"
      watts="$(printf '%s\n' "$watts_raw" | ${awk} '{ printf "%.1f", $1 }')"
      case "$watts" in
        -0.0|0.0)
          if [ -n "$adapter_w" ]; then
            power_label="AC Adapter: ''${adapter_w} W (idle)"
          else
            power_label="Power: 0.0 W"
          fi
          ;;
        -*)
          power_label="Draw: ''${watts#-} W"
          ;;
        *)
          if [ -n "$adapter_w" ]; then
            power_label="Charging: +''${watts} W (''${adapter_w} W AC)"
          else
            power_label="Charging: +''${watts} W"
          fi
          ;;
      esac
    fi

    health_label="Cycles: ''${cycles:-n/a}"
    if [ -n "$raw_max" ] && [ -n "$design" ] && [ "$design" -gt 0 ]; then
      health=$((raw_max * 100 / design))
      if [ "$health" -gt 100 ]; then
        health=100
      fi
      health_label="Health: ''${health}% · ''${cycles:-?} cycles"
    fi

    sketchybar \
      --set battery.status label="$status_label" \
      --set battery.power label="$power_label" \
      --set battery.health label="$health_label" \
      --set battery popup.drawing=on
  '';

  # --- Clock widget + popup (full date, monospace mini-calendar, open Calendar) ---
  clockScript = pkgs.writeShellScript "sketchybar-clock" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.exited.global" ]; then
      sketchybar --set "$NAME" popup.drawing=off
      exit 0
    fi
    sketchybar --set "$NAME" icon="󰥔" label="$(/bin/date '+%H:%M')"
  '';

  clockClickScript = pkgs.writeShellScript "sketchybar-clock-click" ''
    set -u
    drawing="$(sketchybar --query clock | ${jq} -r '.popup.drawing // "off"')"
    if [ "$drawing" = "on" ]; then
      sketchybar --set clock popup.drawing=off
      exit 0
    fi

    ${closeOtherPopups "clock"}

    full_date="$(/bin/date '+%A, %d %b %Y · W%V')"
    today="$(/bin/date '+%-d')"
    args=(--set clock.date label="$full_date")

    # Skip line 1 ("Month Year", already in clock.date), widen columns to 4 chars,
    # bracket today's day (preserving alignment), and highlight the current week row.
    idx=0
    while IFS= read -r line; do
      idx=$((idx + 1))
      [ "$idx" -eq 1 ] && continue
      row=$((idx - 1))
      [ "$row" -gt 7 ] && break
      if [ -n "''${line// /}" ]; then
        if [ "$row" -eq 1 ]; then
          formatted="$(printf '%s\n' "$line" | ${awk} '{
            out = ""
            for (c = 0; c < 7; c++) {
              cell = substr($0, c * 3 + 1, 2)
              out = out sprintf(" %2s ", cell)
            }
            print out
          }')"
          args+=(--set "clock.cal.$row" drawing=on label="$formatted")
        else
          formatted="$(printf '%s\n' "$line" | ${awk} -v today="$today" '{
            out = ""
            for (c = 0; c < 7; c++) {
              cell = substr($0, c * 3 + 1, 2)
              d = cell
              gsub(/ /, "", d)
              if (d != "" && d == today) {
                if (length(d) == 1) out = out " [" d "]"
                else out = out "[" d "]"
              } else {
                out = out sprintf(" %2s ", cell)
              }
            }
            print out
          }')"
          args+=(--set "clock.cal.$row" drawing=on label="$formatted")
        fi
      else
        args+=(--set "clock.cal.$row" drawing=off)
      fi
    done < <(/usr/bin/cal)

    # Hide any unused trailing week rows
    while [ "$idx" -le 8 ]; do
      row=$((idx - 1))
      if [ "$row" -ge 1 ] && [ "$row" -le 7 ]; then
        args+=(--set "clock.cal.$row" drawing=off)
      fi
      idx=$((idx + 1))
    done

    args+=(--set clock popup.drawing=on)
    sketchybar "''${args[@]}"
  '';

  clockCalItems = lib.concatMapStringsSep "\n" (n: ''
    sketchybar --add item clock.cal.${toString n} popup.clock \
      --set clock.cal.${toString n} \
        drawing=off \
        background.drawing=off \
        background.height=18 \
        icon.drawing=off \
        label.width=225 \
        label.align=left \
        label.font="${sketchybar.iconFont}:${
      if n == 1
      then "Bold"
      else "Regular"
    }:12.5" \
        label.color=${
      if n == 1
      then c "accent"
      else c "text"
    } \
        label.padding_left=12 \
        label.padding_right=12 \
        padding_left=4 \
        padding_right=4
  '') (lib.range 1 7);

  # --- Weather widget + popup (current conditions, humidity/wind, 3-day forecast) ---
  weatherScript = pkgs.writeShellScript "sketchybar-weather" ''
    set -u
    if [ "''${SENDER:-}" = "mouse.exited.global" ]; then
      sketchybar --set "$NAME" popup.drawing=off
      exit 0
    fi

    loc=${lib.escapeShellArg sketchybar.weather.location}
    cache="''${TMPDIR:-/tmp}/sketchybar-weather.json"
    data="$(${curl} -fsS --max-time 6 "https://wttr.in/''${loc}?format=j1" 2>/dev/null || true)"
    if [ -z "$data" ]; then
      exit 0
    fi

    temp="$(printf '%s' "$data" | ${jq} -r '.current_condition[0].temp_C // ""' 2>/dev/null || true)"
    code="$(printf '%s' "$data" | ${jq} -r '.current_condition[0].weatherCode // ""' 2>/dev/null || true)"
    if [ -z "$temp" ]; then
      exit 0
    fi

    printf '%s' "$data" > "''${cache}.tmp" && /bin/mv -f "''${cache}.tmp" "$cache"

    # Map WWO weatherCode to JetBrainsMono Nerd Font weather glyphs
    case "$code" in
      113) icon="󰖙" ;; # Clear / Sunny
      116) icon="󰖕" ;; # Partly cloudy
      119|122) icon="󰖐" ;; # Cloudy / Overcast
      143|248|260) icon="󰖑" ;; # Mist / Fog
      200|386|389|392|395) icon="󰖓" ;; # Thunder
      179|182|185|227|230|320|323|326|329|332|335|338|350|362|365|368|371|374|377) icon="󰖘" ;; # Snow / Sleet
      *) icon="󰖗" ;; # Rain / Drizzle / Showers
    esac

    sketchybar --set "$NAME" drawing=on icon="$icon" label="''${temp}°C"
  '';

  weatherClickScript = pkgs.writeShellScript "sketchybar-weather-click" ''
    set -u
    drawing="$(sketchybar --query weather | ${jq} -r '.popup.drawing // "off"')"
    if [ "$drawing" = "on" ]; then
      sketchybar --set weather popup.drawing=off
      exit 0
    fi

    ${closeOtherPopups "weather"}

    cache="''${TMPDIR:-/tmp}/sketchybar-weather.json"
    if [ ! -s "$cache" ]; then
      sketchybar \
        --set weather.now label="No cached forecast yet" \
        --set weather.details drawing=off \
        --set weather.day.0 drawing=off \
        --set weather.day.1 drawing=off \
        --set weather.day.2 drawing=off \
        --set weather popup.drawing=on
      exit 0
    fi

    area="$(${jq} -r '.nearest_area[0].areaName[0].value // ""' "$cache" 2>/dev/null || true)"
    desc="$(${jq} -r '.current_condition[0].weatherDesc[0].value // ""' "$cache" 2>/dev/null || true)"
    feels="$(${jq} -r '.current_condition[0].FeelsLikeC // ""' "$cache" 2>/dev/null || true)"
    humidity="$(${jq} -r '.current_condition[0].humidity // ""' "$cache" 2>/dev/null || true)"
    wind="$(${jq} -r '.current_condition[0].windspeedKmph // ""' "$cache" 2>/dev/null || true)"

    now_label="''${desc:-Weather} · Feels ''${feels:-?}°C"
    if [ -n "$area" ]; then
      details_label="$area · 󰖎 ''${humidity:-?}% · 󰖝 ''${wind:-?} km/h"
    else
      details_label="󰖎 ''${humidity:-?}% · 󰖝 ''${wind:-?} km/h"
    fi

    args=(
      --set weather.now label="$now_label"
      --set weather.details drawing=on label="$details_label"
    )

    for i in 0 1 2; do
      day_date="$(${jq} -r ".weather[$i].date // \"\"" "$cache" 2>/dev/null || true)"
      min_t="$(${jq} -r ".weather[$i].mintempC // \"\"" "$cache" 2>/dev/null || true)"
      max_t="$(${jq} -r ".weather[$i].maxtempC // \"\"" "$cache" 2>/dev/null || true)"
      day_desc="$(${jq} -r ".weather[$i].hourly[4].weatherDesc[0].value // \"\"" "$cache" 2>/dev/null || true)"
      case "$i" in
        0) day_name="Today" ;;
        1) day_name="Tomorrow" ;;
        *) day_name="''${day_date}" ;;
      esac
      if [ -n "$min_t" ] && [ -n "$max_t" ]; then
        args+=(--set "weather.day.$i" drawing=on label="$day_name: ''${min_t}–''${max_t}°C · $day_desc")
      else
        args+=(--set "weather.day.$i" drawing=off)
      fi
    done

    args+=(--set weather popup.drawing=on)
    sketchybar "''${args[@]}"
  '';

  weatherDayItems = lib.concatMapStringsSep "\n" (i: ''
    sketchybar --add item weather.day.${toString i} popup.weather \
      --set weather.day.${toString i} \
        ${popupRow} \
        icon="󰃭" \
        icon.color=${c "lavender"} \
        label=""
  '') (lib.range 0 2);

  # Background bridge streaming Paneru state changes into SketchyBar events
  paneruBridgeScript = pkgs.writeShellScript "sketchybar-paneru-bridge" ''
    set -u
    # Wait briefly if Paneru is still starting up
    while true; do
      ${paneruBin} subscribe --json 2>/dev/null | while IFS= read -r _line; do
        ${config.services.sketchybar.package}/bin/sketchybar --trigger paneru_update >/dev/null 2>&1 || true
      done
      /bin/sleep 1
    done
  '';

  spaceItems = lib.concatMapStringsSep "\n" (n: ''
    sketchybar --add item space.${toString n} left \
      --set space.${toString n} \
        drawing=off \
        icon="${toString n}" \
        icon.font="${labelFont}:Bold:13.0" \
        icon.padding_left=8 \
        icon.padding_right=8 \
        label.drawing=off \
        padding_left=2 \
        padding_right=2 \
        background.color=${c "lavender"} \
        click_script="${lib.optionalString paneru.enable "${paneruBin} send-cmd desktop focus ${toString n}"}"
  '') (lib.range 1 9);
in {
  options.systemmodules.sketchybar = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf sketchybar.enable {
    services.sketchybar = {
      enable = true;

      extraPackages =
        [
          pkgs.jq
          pkgs.gawk
          pkgs.curl
          pkgs.duf
          pkgs.switchaudio-osx
        ]
        ++ lib.optional paneru.enable config.services.paneru.finalPackage;

      config = ''
        #!/usr/bin/env bash

        # Bar geometry & Catppuccin styling (mirrors home/homemodules/waybar)
        sketchybar --bar \
          position=top \
          height=${toString sketchybar.height} \
          y_offset=${toString sketchybar.yOffset} \
          margin=${toString sketchybar.margin} \
          corner_radius=${toString sketchybar.cornerRadius} \
          border_width=${toString sketchybar.borderWidth} \
          border_color=${c "accent"} \
          color=${barBg} \
          blur_radius=${toString sketchybar.blurRadius} \
          shadow=on \
          sticky=on \
          topmost=off \
          padding_left=6 \
          padding_right=6

        # Default pill appearance
        sketchybar --default \
          icon.font="${sketchybar.iconFont}:Bold:15.0" \
          icon.color=${fg} \
          icon.padding_left=8 \
          icon.padding_right=4 \
          label.font="${labelFont}:Bold:13.0" \
          label.color=${fg} \
          label.padding_left=2 \
          label.padding_right=8 \
          padding_left=4 \
          padding_right=4 \
          background.height=24 \
          background.corner_radius=8 \
          background.drawing=on

        sketchybar --add event paneru_update
        sketchybar --add event caffeinate_change

        # --- Left: Launcher, Spaces, Active Window ---
        sketchybar --add item launcher left \
          --set launcher \
            icon="" \
            icon.font="${sketchybar.iconFont}:Bold:18.0" \
            icon.padding_left=10 \
            icon.padding_right=10 \
            label.drawing=off \
            background.color=${c "accent"} \
            click_script="open -a Raycast"

        ${spaceItems}

        sketchybar --set space.1 \
          script="${spacesScript}" \
          --subscribe space.1 paneru_update space_change display_change

        sketchybar --add item front_app left \
          --set front_app \
            icon.drawing=off \
            label.padding_left=10 \
            label.padding_right=10 \
            label.max_chars=40 \
            background.color=${c "maroon"} \
            script="${frontAppScript}" \
          --subscribe front_app front_app_switched paneru_update

        # --- Center: Media (Now Playing) ---
        sketchybar --add item media center \
          --set media \
            drawing=off \
            label.max_chars=45 \
            background.color=${c "accent"} \
            script="${mediaScript}" \
          --subscribe media media_change

        # --- Right (added right-to-left: caffeinate · volume · network · disk · cpu · memory · battery · clock · weather) ---
        ${lib.optionalString sketchybar.weather.enable ''
          sketchybar --add item weather right \
            --set weather \
              drawing=off \
              update_freq=900 \
              background.color=${c "lavender"} \
              ${popupParent} \
              script="${weatherScript}" \
              click_script="${weatherClickScript}" \
            --subscribe weather wifi_change system_woke mouse.exited.global

          sketchybar --add item weather.now popup.weather \
            --set weather.now \
              ${popupRow} \
              icon="󰖕" \
              label.font="${labelFont}:Bold:13.0"

          sketchybar --add item weather.details popup.weather \
            --set weather.details \
              ${popupRow} \
              icon="󰍎" \
              icon.color=${c "subtext1"} \
              label.color=${c "subtext1"}

          ${weatherDayItems}

          sketchybar --add item weather.open popup.weather \
            --set weather.open \
              ${popupRow} \
              icon="󰏌" \
              icon.color=${c "lavender"} \
              label="Open Weather" \
              label.color=${c "lavender"} \
              click_script="open -a Weather; sketchybar --set weather popup.drawing=off"
        ''}

        sketchybar --add item clock right \
          --set clock \
            update_freq=10 \
            background.color=${c "sky"} \
            ${popupParent} \
            script="${clockScript}" \
            click_script="${clockClickScript}" \
          --subscribe clock mouse.exited.global

        sketchybar --add item clock.date popup.clock \
          --set clock.date \
            ${popupRow} \
            icon="󰃭" \
            icon.color=${c "sky"} \
            label.font="${labelFont}:Bold:13.0"

        ${clockCalItems}

        sketchybar --add item clock.open popup.clock \
          --set clock.open \
            ${popupRow} \
            icon="󰏌" \
            icon.color=${c "sky"} \
            label="Open Calendar" \
            label.color=${c "sky"} \
            click_script="open -a Calendar; sketchybar --set clock popup.drawing=off"

        sketchybar --add item battery right \
          --set battery \
            update_freq=60 \
            background.color=${c "sapphire"} \
            ${popupParent} \
            script="${batteryScript}" \
            click_script="${batteryClickScript}" \
          --subscribe battery system_woke power_source_change mouse.exited.global

        sketchybar --add item battery.status popup.battery \
          --set battery.status \
            ${popupRow} \
            icon="󰁹" \
            icon.color=${c "sapphire"} \
            label.font="${labelFont}:Bold:13.0"

        sketchybar --add item battery.power popup.battery \
          --set battery.power \
            ${popupRow} \
            icon="󱐋" \
            icon.color=${c "yellow"}

        sketchybar --add item battery.health popup.battery \
          --set battery.health \
            ${popupRow} \
            icon="󰓅" \
            icon.color=${c "green"}

        sketchybar --add item battery.settings popup.battery \
          --set battery.settings \
            ${popupRow} \
            icon="󰒓" \
            icon.color=${c "sapphire"} \
            label="Open Battery Settings" \
            label.color=${c "sapphire"} \
            click_script='open "x-apple.systempreferences:com.apple.Battery-Settings.extension"; sketchybar --set battery popup.drawing=off'

        sketchybar --add item memory right \
          --set memory \
            update_freq=5 \
            background.color=${c "teal"} \
            script="${memoryScript}" \
            click_script="${kitty} --title=Btop btop"

        sketchybar --add item cpu right \
          --set cpu \
            update_freq=3 \
            background.color=${c "green"} \
            script="${cpuScript}" \
            click_script="${kitty} --title=Macmon ${macmon}"

        sketchybar --add item disk right \
          --set disk \
            update_freq=30 \
            background.color=${c "yellow"} \
            script="${diskScript}" \
            click_script="${kitty} --hold --title=Duf ${duf}"

        sketchybar --add item network right \
          --set network \
            update_freq=15 \
            background.color=${c "peach"} \
            ${popupParent} \
            script="${networkScript}" \
            click_script="${networkClickScript}" \
          --subscribe network wifi_change mouse.exited.global

        sketchybar --add item network.iface popup.network \
          --set network.iface \
            ${popupRow} \
            icon="󰖩" \
            icon.color=${c "peach"} \
            label.font="${labelFont}:Bold:13.0"

        sketchybar --add item network.ip popup.network \
          --set network.ip \
            ${popupRow} \
            icon="󰩟" \
            icon.color=${c "sky"} \
            click_script="${networkCopyIpScript}"

        sketchybar --add item network.gateway popup.network \
          --set network.gateway \
            ${popupRow} \
            icon="󰑩" \
            icon.color=${c "subtext1"}

        sketchybar --add item network.vpn popup.network \
          --set network.vpn \
            ${popupRow} \
            icon="󰒘" \
            icon.color=${c "subtext0"}

        sketchybar --add item network.settings popup.network \
          --set network.settings \
            ${popupRow} \
            icon="󰒓" \
            icon.color=${c "peach"} \
            label="Open Network Settings" \
            label.color=${c "peach"} \
            click_script='open "x-apple.systempreferences:com.apple.Network-Settings.extension"; sketchybar --set network popup.drawing=off'

        sketchybar --add item volume right \
          --set volume \
            background.color=${c "maroon"} \
            ${popupParent} \
            script="${volumeScript}" \
            click_script="${volumeClickScript}" \
          --subscribe volume volume_change mouse.exited.global

        sketchybar --add slider volume.slider popup.volume 190 \
          --set volume.slider \
            background.drawing=off \
            icon.drawing=off \
            label.drawing=off \
            padding_left=12 \
            padding_right=12 \
            slider.highlight_color=${c "accent"} \
            slider.background.height=6 \
            slider.background.corner_radius=3 \
            slider.background.color=${c "surface1"} \
            slider.knob="●" \
            slider.knob.color=${c "text"} \
            slider.knob.font="${sketchybar.iconFont}:Bold:14.0" \
            script="${volumeSliderScript}" \
          --subscribe volume.slider mouse.clicked volume_change

        sketchybar --add item volume.mute popup.volume \
          --set volume.mute \
            ${popupRow} \
            icon="󰝟" \
            icon.color=${c "maroon"} \
            label="Mute" \
            click_script="${volumeMuteScript}"

        sketchybar --add item caffeinate right \
          --set caffeinate \
            icon="󰾪" \
            icon.color=${c "subtext1"} \
            icon.padding_left=8 \
            icon.padding_right=8 \
            label.drawing=off \
            update_freq=10 \
            background.color=${c "surface1"} \
            script="${caffeinateScript}" \
            click_script="${caffeinateToggleScript}" \
          --subscribe caffeinate caffeinate_change system_woke

        sketchybar --update
      '';
    };

    # Stream Paneru events into SketchyBar without polling when Paneru is enabled
    launchd.user.agents.sketchybar-paneru-bridge = lib.mkIf paneru.enable {
      serviceConfig = {
        Label = "org.nixos.sketchybar-paneru-bridge";
        ProgramArguments = ["${paneruBridgeScript}"];
        KeepAlive = true;
        RunAtLoad = true;
        ThrottleInterval = 2;
      };
    };
  };
}
