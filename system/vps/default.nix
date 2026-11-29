{
  config,
  lib,
  mylib,
  hostname,
  pkgs,
  ...
}: let
  ports = mylib.ports.vps;
in {
  imports = [
    ./disks.nix
    ../services/nixos/gatus.nix
  ];

  # 1 vCPU, 1 GB RAM, 10 GB disk, so we keep a minimal config
  system.stateVersion = "26.11";

  systemmodules = {
    bootloader = {
      enable = true;

      # The VM boots via UEFI (Secure Boot is off) and disko mounts the ESP at
      # /boot, which is also the module's default efiSysMountPoint.
      loader = "systemd-boot";
    };

    # The OPNsense WireGuard firewall lets the VPS reach thinknix on :80 for
    # the public reverse proxy but not servenix directly. Alloy therefore
    # pushes through thinknix, which proxies to Loki on servenix.
    monitoring-agent.logs.lokiUrl = "http://192.168.86.26";

    docker.enable = false;

    # Build on nixinator and pull from its binary cache.
    remote-build.enable = true;

    network = {
      inherit hostname;

      # IPv4 comes from DHCP (2.31.177.253/32 via the private gateway
      # 172.31.1.1), IPv6 is static /64 with the link-local gateway.
      networks."10-eth0" = {
        enable = true;

        matchConfig.Name = "eth0";

        address = ["2a01:4f8:1c16:4ad1::1/64"];
        routes = [
          {
            Gateway = "fe80::1";
            # Hetzner's own netplan marks this route "on-link"
            GatewayOnLink = true;
          }
        ];

        networkConfig = {
          DHCP = "ipv4";
          IPv6AcceptRA = false;
          DNS = ["8.8.8.8" "8.8.4.4"];
        };

        linkConfig.RequiredForOnline = "routable";
      };

      # 22 is opened by the ssh module, 80/443 by the caddy module,
      # 222 is the HAProxy gitea stream, 51820/udp is WireGuard.
      # nixinator is no longer streamed, it is reached through this host's
      # sshd with ProxyJump now, so fail2ban sees the real client addresses.
      allowedTCPPorts = [ports.giteaSsh];
      allowedUDPPorts = [ports.wireguard];
    };

    caddy = {
      enable = true;

      httpPort = ports.caddyHttp;
      httpsPort = ports.caddyHttps;
      autoHttps = true;

      # *.vps.chriphost.gay is a wildcard, so it has to be issued via DNS-01
      dnsProvider = "hetzner";
      acmeDomain = "*.vps.chriphost.gay";
      acmeCertName = "vps.chriphost.gay";

      openFirewall = true;
    };
  };

  # The wildcard does not cover the apex, so add it as an extra SAN instead of
  # serving a certificate without a matching name on https://vps.chriphost.gay.
  security.acme.certs."vps.chriphost.gay".extraDomainNames = ["vps.chriphost.gay"];

  # The Ubuntu image renamed the NIC to eth0 via netplan. On NixOS the kernel
  # name would be enp1s0/ens3 depending on the PCI slot, so pin it by MAC.
  # NOTE: the MAC changes if the server is ever deleted and recreated.
  systemd.network.links."10-wan" = {
    matchConfig.MACAddress = "92:00:0a:63:76:7a";
    linkConfig.Name = "eth0";
  };

  sops.secrets."wireguard-vps-private-key" = {};

  networking.wireguard.interfaces.wg0 = {
    # IPv4 for the LAN/VPS routing, IPv6 ULA for clients that want IPv6
    # through the tunnel (NATed to the VPS's public /64 below).
    ips = ["10.10.10.1/24" "fd10:10:10::1/64"];
    listenPort = ports.wireguard;
    privateKeyFile = config.sops.secrets."wireguard-vps-private-key".path;

    peers = [
      {
        # OPNsense: default route into the LAN for the public vhosts
        publicKey = "bsvabi6V4XZx7ZS/53Tai0s1n0Tf/6KRvMn+9yNnymY=";
        allowedIPs = [
          "10.10.10.2/32"
          "fd10:10:10::2/128"
          "192.168.86.0/24"
          "fd00::/64"
        ];
      }
      {
        # iPhone
        publicKey = "qcJPgz/N3y+QMac5kfLKDgouIcWnLD+uPpe4JTEB4G0=";
        allowedIPs = [
          "10.10.10.3/32"
          "fd10:10:10::3/128"
        ];
      }
      {
        # MacBook (darwinix)
        publicKey = "NWR4q7m+MrB9Y8TzBHAVkGoSt4x28D1dqT+tNeSCnQM=";
        allowedIPs = [
          "10.10.10.4/32"
          "fd10:10:10::4/128"
        ];
      }
    ];
  };

  # Peers route their internet traffic through WireGuard
  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv6.conf.all.forwarding" = 1;
    "net.ipv6.conf.default.forwarding" = 1;
  };

  networking.nat = {
    enable = true;
    externalInterface = "eth0";
    internalInterfaces = ["wg0"];
  };

  # The NixOS nat module is IPv4-only. Masquerade the WireGuard ULA to the
  # VPS's public /64 so tunnel clients get working IPv6.
  networking.nftables.tables.nat6 = {
    family = "ip6";
    content = ''
      chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;

        oifname "eth0" ip6 saddr fd10:10:10::/64 masquerade
      }
    '';
  };

  services.prometheus.exporters.wireguard = {
    enable = true;
    listenAddress = "10.10.10.1";
    port = ports.wireguardExporter;
    interfaces = ["wg0"];
  };

  services.prometheus.exporters.fail2ban = {
    enable = true;
    listenAddress = "10.10.10.1";
    port = ports.fail2banExporter;
  };

  # The nixpkgs module hardcodes F2B_WEB_LISTEN_ADDRESS to 127.0.0.1 (the
  # listenAddress option is only used for the firewall). Override it so
  # Prometheus can scrape over WireGuard.
  systemd.services.prometheus-fail2ban-exporter.environment.F2B_WEB_LISTEN_ADDRESS =
    lib.mkForce "10.10.10.1:${toString ports.fail2banExporter}";

  # fail2ban-exporter only exposes counts, not the banned IP list. Publish the
  # list through node_exporter's textfile collector for the dashboard.
  systemd.services.fail2ban-banned-ips = {
    description = "Export banned fail2ban IPs for Prometheus";
    after = ["fail2ban.service"];
    path = [pkgs.fail2ban pkgs.coreutils pkgs.gnused];
    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };

    script = ''
      out=${config.systemmodules.monitoring-agent.textfileDirectory}/fail2ban.prom
      mkdir -p "$(dirname "$out")"
      tmp="$out.tmp"
      : > "$tmp"

      jails=$(fail2ban-client status 2>/dev/null | sed -n 's/^Jail list:[[:space:]]*//p' || true)
      for jail in $(printf '%s' "$jails" | tr ',' ' '); do
        fail2ban-client status "$jail" 2>/dev/null |
          sed -n 's/.*Banned IP list:[[:space:]]*//p' |
          tr ' ' '\n' |
          while IFS= read -r ip; do
            if [ -n "$ip" ]; then
              echo "fail2ban_banned_ip{jail=\"$jail\",ip=\"$ip\"} 1" >> "$tmp"
            fi
          done
      done

      mv "$tmp" "$out"
    '';
  };

  systemd.timers.fail2ban-banned-ips = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "5m";
      OnUnitActiveSec = "5m";
      Persistent = true;
    };
  };

  services.haproxy = {
    enable = true;

    config = ''
      global
        log stdout format raw local0
        maxconn 200

      defaults
        mode tcp
        log global
        timeout connect 5s
        timeout client  1h
        timeout server  1h

      # Gitea SSH
      frontend fe_gitea_ssh
        bind :${toString ports.giteaSsh}
        default_backend gitea_ssh

      backend gitea_ssh
        server servenix 192.168.86.25:${toString mylib.ports.servenix.giteaSsh} check
    '';
  };

  # Thinknix terminates TLS for *.local.chriphost.gay, VPS terminates TLS
  # for *.vps.chriphost.gay
  services.caddy.virtualHosts = let
    upstream = "reverse_proxy http://192.168.86.26:${toString mylib.ports.thinknix.caddyHttp}";
  in {
    "vps.chriphost.gay" = {
      useACMEHost = "vps.chriphost.gay";
      extraConfig = "redir https://status.vps.chriphost.gay{uri} 302";
    };

    # Browsers often autocomplete the apex to www.; the wildcard would
    # otherwise forward it to thinknix, which has no vhost for it.
    "www.vps.chriphost.gay" = {
      useACMEHost = "vps.chriphost.gay";
      extraConfig = "redir https://status.vps.chriphost.gay{uri} 302";
    };

    "*.vps.chriphost.gay" = {
      useACMEHost = "vps.chriphost.gay";
      extraConfig = upstream;
    };

    # External watchdog. More specific than the wildcard above, so it is
    # served locally instead of being forwarded to thinknix.
    "status.vps.chriphost.gay" = {
      useACMEHost = "vps.chriphost.gay";
      extraConfig = "reverse_proxy 127.0.0.1:${toString ports.gatus}";
    };

    # Caddy's own metrics, scraped by Prometheus over WireGuard.
    "http://10.10.10.1:${toString ports.caddyMetrics}" = {
      extraConfig = "metrics";
    };
  };

  networking.firewall.extraInputRules = ''
    iifname "wg0" ip saddr { 192.168.86.25, 10.10.10.0/24 } tcp dport { ${toString ports.caddyMetrics}, ${toString ports.wireguardExporter}, ${toString ports.fail2banExporter} } accept
  '';

  # Hardware limitations
  nix.settings = {
    max-jobs = 2;
    cores = 2;
  };

  zramSwap.enable = true;

  # The VM has no GPU/serial console; keep the default kernel.
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_net"
    "virtio_scsi"
    "sd_mod"
    "ata_piix"
  ];
}
