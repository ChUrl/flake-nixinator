{
  lib,
  mylib,
  ...
}: let
  inherit (lib) mkEnableOption mkOption types;
  inherit (mylib.modules) mkBoolOption;
in {
  enable = mkEnableOption "Systemd Network Configuration";

  useNetworkManager = mkEnableOption "Use NetworkManager instead of systemd-networkd";

  hostname = mkOption {
    type = types.str;
    description = "The System's Hostname";
    example = "nixinator";
  };

  nameservers = mkOption {
    type = types.listOf types.str;
    default = [];
    example = ["192.168.86.26"];
    description = "Static DNS servers prepended by NetworkManager (leave empty on roaming hosts).";
  };

  wireless.enable = mkBoolOption false "Enable Wi-Fi support via iwd.";

  vpn.enable = mkBoolOption false "Install OpenVPN and OpenConnect CLI + NetworkManager plugins.";

  networks = mkOption {
    type = types.attrs;
    default = {};
    description = "Systemd-Networkd Networks";
  };

  profiles = mkOption {
    type = types.attrs;
    default = {};
    description = "NetworkManager Profiles";
  };

  allowedTCPPorts = mkOption {
    type = types.listOf types.port;
    default = [];
    description = "Open TCP Ports in the Firewall";
  };

  allowedUDPPorts = mkOption {
    type = types.listOf types.port;
    default = [];
    description = "Open UDP Ports in the Firewall";
  };
}
