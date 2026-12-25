{
  inputs,
  hostname,
  lib,
  mylib,
  config,
  pkgs,
  system,
  username,
  headless,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix

    # General services
    ../services/nixos/adguard.nix
    ../services/docker/arcane.nix
  ];

  networking.tempAddresses = "disabled";

  networking.firewall.extraInputRules = ''
    ip saddr 192.168.86.25 tcp dport ${toString mylib.ports.thinknix.caddyMetrics} accept
  '';

  systemmodules = {
    remote-build.enable = true;

    authelia.enable = true;

    caddy = {
      enable = true;

      # Entrypoint for LAN and WAN.
      httpPort = mylib.ports.thinknix.caddyHttp;
      httpsPort = mylib.ports.thinknix.caddyHttps;
      autoHttps = true;
      dnsProvider = "hetzner";
      autheliaUrl = "http://127.0.0.1:${toString mylib.ports.thinknix.authelia}";

      # AdGuard answers NODATA for TXT below *.local.chriphost.gay, so the
      # propagation check must not use the LAN resolver.
      acmeResolver = "8.8.8.8:${toString mylib.ports.external.dns}";
      trustedProxies = ["10.10.10.1/32" "fd10:10:10::1/128"];

      openFirewall = true;
    };

    docker.networks = [
      {
        name = "behind-nginx";
        disable_masquerade = false;

        ipv6.enable = true;
        ipv6.subnet = "fd00:1::/64";
        # ipv6.gateway = "fd00::5";
      }
    ];

    restic = {
      enable = true;

      extraBackupArgs = [
        "--exclude-caches"
        "--cleanup-cache"
      ];

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 3"
      ];
    };

    network = {
      useNetworkManager = false;
      networks = {
        "10-ether-1G" = mylib.networking.mkStaticSystemdNetwork {
          interface = "ens18";
          ips = ["192.168.86.26/24"];
          routers = ["192.168.86.5"]; # Don't add "fd00::5", rely on router advertisement instead
          nameservers = ["8.8.8.8" "8.8.4.4" "2001:4860:4860::8888" "2001:4860:4860::8844"]; # NOTE: Use reliable DNS for servers instead of 127.0.0.1
          routable = true;
          privacy = "no";
          extraAddresses = ["fd00::1a/64"]; # IPv6 ULA — declared without creating a route
        };
      };

      # The Caddy ports are opened by the caddy systemmodule and the DNS port
      # by the adguard service. giteaSsh is the haproxy stream to servenix.
      allowedTCPPorts = [
        mylib.ports.thinknix.giteaSsh
      ];
      allowedUDPPorts = [];
    };
  };

  services = {
    # Forward thinknix giteaSsh to servenix giteaSsh, otherwise all .git/config paths would
    # have to be updated to servenix.chriphost.gay, as local.chriphost.gay now
    # points to thinknix (LAN/WAN entry + TLS termination lives there)
    haproxy = {
      enable = true;
      config = ''
        defaults
          mode tcp
          timeout connect 5s
          timeout client  1h
          timeout server  1h

        frontend gitea-ssh-frontend
          bind :${toString mylib.ports.thinknix.giteaSsh}
          default_backend gitea-ssh

        backend gitea-ssh
          server servenix 192.168.86.25:${toString mylib.ports.servenix.giteaSsh}
      '';
    };

    # This host is the entry for LAN and WAN: everything that is hosted on
    # servenix is forwarded to its Caddy over HTTP inside the LAN (see
    # system/servenix/default.nix). Only thinknix terminates TLS and uses
    # Authelia, so there is only one certificate store.
    caddy.virtualHosts =
      # Public names, forwarded by the VPS over WireGuard with the Host header
      # preserved. TLS terminates at the VPS, so these are plain HTTP here.
      lib.genAttrs [
        "f10.vps.chriphost.gay"
        "f11.vps.chriphost.gay"
        "f12.vps.chriphost.gay"
        "f11pb.vps.chriphost.gay"
        "f12pb.vps.chriphost.gay"
        "gitea.vps.chriphost.gay"
        "immich.vps.chriphost.gay"
        "jellyfin.vps.chriphost.gay"
        "nextcloud.vps.chriphost.gay"
        "ntfy.vps.chriphost.gay"
        # Keep this: browsers load the Euro-Office editor from this origin.
        "office.vps.chriphost.gay"
        "paperless.vps.chriphost.gay"
        "rewind.vps.chriphost.gay"
        "time.vps.chriphost.gay"
      ] (h: {
        hostName = "http://${h}";
        extraConfig = "reverse_proxy http://192.168.86.25:${toString mylib.ports.servenix.caddyHttp}";
      })
      // {
        # The services on this host (authelia, adguard, arcane)
        # declare their own vhosts, see systemmodules.caddy.vhosts.

        # Devices that are not hosted here or on servenix
        "hass.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.55:${toString mylib.ports.external.hass}";
        };

        # Caddy's own metrics, scraped by Prometheus from servenix.
        "http://192.168.86.26:${toString mylib.ports.thinknix.caddyMetrics}" = {
          extraConfig = "metrics";
        };

        # Loki ingest proxy for the VPS. The OPNsense WireGuard firewall only
        # allows the VPS to reach thinknix on :80, so the VPS pushes logs here
        # and Caddy forwards them to Loki on servenix.
        "http://192.168.86.26" = {
          extraConfig = ''
            @vps_push {
              remote_ip 10.10.10.1
              path /loki/api/v1/push
            }
            handle @vps_push {
              reverse_proxy http://192.168.86.25:${toString mylib.ports.servenix.loki}
            }
            handle {
              respond 403
            }
          '';
        };

        "switch.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.2:${toString mylib.ports.external.http}";
        };

        "wifi.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.3:${toString mylib.ports.external.http}";
        };

        "synology.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.15:${toString mylib.ports.external.synology}";
        };

        "amp.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.35:${toString mylib.ports.external.amp}";
        };

        "truenas.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = ''
            reverse_proxy https://192.168.86.20:${toString mylib.ports.external.https} {
              transport http {
                tls_insecure_skip_verify
              }
            }
          '';
        };

        "pve.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = ''
            reverse_proxy https://192.168.86.4:${toString mylib.ports.external.proxmox} {
              transport http {
                tls_insecure_skip_verify
              }
            }
          '';
        };

        "pvf.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = ''
            reverse_proxy https://192.168.86.13:${toString mylib.ports.external.proxmox} {
              transport http {
                tls_insecure_skip_verify
              }
            }
          '';
        };

        "opnsense.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          # NOTE: Pinned to HTTP/1.1 so caddy doesn't switch to QUIC,
          #       which is rejected by opnsense
          extraConfig = ''
            reverse_proxy https://192.168.86.5:${toString mylib.ports.external.https} {
              transport http {
                versions 1.1
                tls_insecure_skip_verify
              }
            }
          '';
        };

        # Everything else that lives on servenix. Thinknix only terminates TLS
        # and forwards to servenix's Caddy, which does the actual routing.
        "*.local.chriphost.gay" = {
          useACMEHost = "local.chriphost.gay";
          extraConfig = "reverse_proxy http://192.168.86.25:${toString mylib.ports.servenix.caddyHttp}";
        };

        "http://hass.vps.chriphost.gay" = {
          extraConfig = "reverse_proxy http://192.168.86.55:${toString mylib.ports.external.hass}";
        };

        # Plain-HTTP side. Defining a site on :80 disables Caddy's automatic
        # HTTP→HTTPS redirects, so the redirect for the LAN names is repeated
        # here. Everything else gets a clear 404 — otherwise a public name that
        # the VPS forwards but that has no vhost here would bounce between
        # VPS:443 and this :80 forever.
        ":${toString mylib.ports.thinknix.caddyHttp}" = {
          extraConfig = ''
            @local host *.local.chriphost.gay
            redir @local https://{host}{uri} 308

            respond "no vhost for this host" 404
          '';
        };
      };

    # Configure keymap in X11
    xserver = {
      xkb.layout = "us";
      xkb.variant = "altgr-intl";
    };

    qemuGuest.enable = true;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.11"; # Did you read the comment?
}
