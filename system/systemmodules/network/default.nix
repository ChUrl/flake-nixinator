{
  config,
  lib,
  mylib,
  pkgs,
  headless,
  ...
}: let
  cfg = config.systemmodules.network;
  portCollisions = mylib.ports.hostCollisions cfg.hostname;
in {
  options.systemmodules.network = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf cfg.enable {
    # NetworkManager keeps its connection profiles and state here
    systemmodules.impermanence.directories = lib.optionals cfg.useNetworkManager [
      "/etc/NetworkManager"
      "/var/lib/NetworkManager"
    ];

    services.resolved = {
      enable = lib.mkDefault true;

      settings.Resolve = {
        DNS = config.networking.nameservers;
        DNSOverTLS = false;
        DNSSEC = false;
        Domains = config.networking.search;
        LLMNR = false;
        DNSStubListener = false;
      };
    };

    programs.nm-applet.enable = cfg.useNetworkManager && !headless;

    # Main Networks
    systemd.network = {
      enable = !cfg.useNetworkManager;
      wait-online.timeout = 10;

      # Don't wait for all networks to be configured, as e.g. wg0 will only be upon manual activation
      wait-online.anyInterface = true;

      inherit (cfg) networks;
    };

    systemmodules.polkit.allowedActions = lib.mkIf cfg.useNetworkManager [
      # List NM permissions by running "nmcli general permissions"
      "org.freedesktop.NetworkManager.settings.modify.system"
    ];

    environment.systemPackages = lib.optionals cfg.vpn.enable (with pkgs; [
      openvpn
      openconnect
    ]);

    # General Networking Settings
    networking = {
      hostName = cfg.hostname;
      enableIPv6 = true;

      networkmanager = {
        enable = cfg.useNetworkManager;
        ensureProfiles.profiles = cfg.profiles;

        plugins = lib.optionals cfg.vpn.enable (with pkgs; [
          networkmanager-openvpn
          networkmanager-openconnect
        ]);

        insertNameservers = cfg.nameservers;

        wifi = lib.mkIf cfg.wireless.enable {
          backend = "iwd";
        };
      };

      useDHCP = false; # Default: true, don't use with networkd
      dhcpcd.enable = false; # Don't use with networkd
      useNetworkd = false;

      wireless = {
        enable = lib.mkDefault false; # Enables wireless support via wpa_supplicant.
        iwd.enable = lib.mkDefault cfg.wireless.enable;
      };

      nftables.enable = true;
      firewall = {
        enable = true;
        inherit (cfg) allowedTCPPorts allowedUDPPorts;
      };
    };

    # Required when NetworkManager is used so NFS mounts wait for links.
    systemd.services.NetworkManager-wait-online.enable = cfg.useNetworkManager;

    # Verify the host's central port table (lib/ports.nix) has no duplicate
    # TCP or UDP port assignments.
    assertions = [
      {
        assertion = portCollisions == [];
        message = ''
          Duplicate port assignments in lib/ports.nix for host ${cfg.hostname}:
          ${lib.concatStringsSep "\n" portCollisions}
        '';
      }
    ];
  };
}
