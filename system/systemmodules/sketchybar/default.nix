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
  fg = c "mantle";

  jq = "${pkgs.jq}/bin/jq";
  awk = "${pkgs.gawk}/bin/awk";
  curl = "${pkgs.curl}/bin/curl";
  kitty = "${pkgs.kitty}/bin/kitty";
  duf = "${pkgs.duf}/bin/duf";
  macmon = "${pkgs.macmon}/bin/macmon";
  paneruBin =
    if paneru.enable
    then lib.getExe config.services.paneru.finalPackage
    else "";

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

  # Volume widget (mirrors Waybar pulseaudio, maroon pill)
  volumeScript = pkgs.writeShellScript "sketchybar-volume" ''
    set -u
    muted="$(/usr/bin/osascript -e 'output muted of (get volume settings)' 2>/dev/null || echo false)"
    if [ -n "''${INFO:-}" ]; then
      vol="$INFO"
    else
      vol="$(/usr/bin/osascript -e 'output volume of (get volume settings)' 2>/dev/null || echo 0)"
    fi
    if [ "$muted" = "true" ] || [ "$vol" = "0" ]; then
      sketchybar --set "$NAME" icon="󰝟" label=""
    else
      sketchybar --set "$NAME" icon="󰕾" label="''${vol}%"
    fi
  '';

  volumeToggleScript = pkgs.writeShellScript "sketchybar-volume-toggle" ''
    /usr/bin/osascript -e 'set volume output muted (not (output muted of (get volume settings)))'
    sketchybar --trigger volume_change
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

  # Network widget (mirrors Waybar network, peach pill)
  networkScript = pkgs.writeShellScript "sketchybar-network" ''
    set -u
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

  # Battery widget (mirrors Waybar battery, sapphire -> peach <=30% -> red <=15%)
  batteryScript = pkgs.writeShellScript "sketchybar-battery" ''
    set -u
    info="$(/usr/bin/pmset -g batt 2>/dev/null)"
    pct="$(printf '%s' "$info" | ${awk} -F'[\t;%]' 'NR==2 { gsub(/ /, "", $2); print $2 }')"
    pct="''${pct:-0}"

    bg="${c "sapphire"}"
    if printf '%s' "$info" | /usr/bin/grep -q "AC Power"; then
      if printf '%s' "$info" | /usr/bin/grep -q "; charging;"; then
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

  # Clock widget (mirrors Waybar clock, sky pill)
  clockScript = pkgs.writeShellScript "sketchybar-clock" ''
    sketchybar --set "$NAME" icon="󰥔" label="$(/bin/date '+%H:%M')"
  '';

  # Weather widget (lavender pill, click opens Apple Weather)
  weatherScript = pkgs.writeShellScript "sketchybar-weather" ''
    set -u
    loc=${lib.escapeShellArg sketchybar.weather.location}
    data="$(${curl} -fsS --max-time 6 "https://wttr.in/''${loc}?format=j1" 2>/dev/null || true)"
    if [ -z "$data" ]; then
      exit 0
    fi

    temp="$(printf '%s' "$data" | ${jq} -r '.current_condition[0].temp_C // ""' 2>/dev/null || true)"
    code="$(printf '%s' "$data" | ${jq} -r '.current_condition[0].weatherCode // ""' 2>/dev/null || true)"
    if [ -z "$temp" ]; then
      exit 0
    fi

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
              script="${weatherScript}" \
              click_script="open -a Weather" \
            --subscribe weather wifi_change system_woke
        ''}

        sketchybar --add item clock right \
          --set clock \
            update_freq=10 \
            background.color=${c "sky"} \
            script="${clockScript}" \
            click_script="open -a Calendar"

        sketchybar --add item battery right \
          --set battery \
            update_freq=60 \
            background.color=${c "sapphire"} \
            script="${batteryScript}" \
          --subscribe battery system_woke power_source_change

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
            script="${networkScript}" \
          --subscribe network wifi_change

        sketchybar --add item volume right \
          --set volume \
            background.color=${c "maroon"} \
            script="${volumeScript}" \
            click_script="${volumeToggleScript}" \
          --subscribe volume volume_change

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
