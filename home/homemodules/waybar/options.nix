{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Waybar";

  monitors = mkOption {
    type = types.listOf types.str;
    example = ''["HDMI-A-1", "DP-1"]'';
    description = "What monitor to display the Waybar on";
  };

  mprisMonitors = mkOption {
    type = types.nullOr (types.listOf types.str);
    default = null;
    example = ''["DP-1"]'';
    description = "Monitors that should show the mpris widget (null = all monitors in `monitors`).";
  };

  showGpu = mkBoolOption false "Show NVIDIA GPU utilization/temperature widget";
  showBattery = mkBoolOption false "Show laptop battery widget";
  showSystemdFailed = mkBoolOption false "Show systemd failed-units indicator";

  networkInterface = mkOption {
    type = types.nullOr types.str;
    default = null;
    example = "enp8s0";
    description = "Pin the network widget to a specific interface (null auto-detects Wi-Fi/Ethernet with tooltip).";
  };

  timezone = mkOption {
    type = types.str;
    default = "Europe/Berlin";
    description = "Clock widget timezone.";
  };
}
