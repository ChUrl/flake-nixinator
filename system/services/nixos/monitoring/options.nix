{
  lib,
  mylib,
  ...
}: let
  inherit (lib) mkEnableOption mkOption types;
  inherit (mylib.modules) mkBoolOption;
in {
  enable = mkEnableOption "the central Prometheus/Grafana monitoring stack";

  grafanaPort = mkOption {
    type = types.port;
    default = mylib.ports.servenix.grafana;
    description = ''
      Loopback port of Grafana.
    '';
  };

  prometheusPort = mkOption {
    type = types.port;
    default = mylib.ports.servenix.prometheus;
    description = "Loopback port of Prometheus.";
  };

  alertmanagerPort = mkOption {
    type = types.port;
    default = mylib.ports.servenix.alertmanager;
    description = "Loopback port of Alertmanager.";
  };

  retentionTime = mkOption {
    type = types.str;
    default = "30d";
    description = "How long Prometheus keeps samples (e.g. `30d`, `1y`).";
  };

  prometheusDataDir = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = ''
      Move Prometheus' time-series database to this directory (e.g. a
      dedicated SSD). It is bind-mounted over the service's state directory;
      the directory is created with mode 0700 and owned by `prometheus`.

      Leave null to keep the data under /var/lib.
    '';
    example = ''"/home/christoph/ssd/prometheus"'';
  };

  lokiDataDir = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = ''
      Move Loki's data to this directory (e.g. a dedicated SSD). Bind-mounted
      over `/var/lib/loki` and owned by `loki`. Leave null to keep under `/var/lib`.
    '';
    example = ''"/home/christoph/ssd/loki"'';
  };

  lokiAllowedSources = mkOption {
    type = types.listOf types.str;
    default = [];
    description = "Source addresses allowed to push logs to Loki over the firewall.";
  };

  publicDomain = mkOption {
    type = types.str;
    default = "chriphost.gay";
    description = "Public root domain probed by the dns_public blackbox check.";
  };

  ntfyUrl = mkOption {
    type = types.str;
    default = "http://127.0.0.1:${toString mylib.ports.servenix.ntfy}";
    description = "Base URL of the ntfy server Alertmanager publishes to.";
  };

  ephemeralNodes = mkOption {
    type = types.listOf types.str;
    default = [];
    description = "Node names excluded from the HostDown alert (e.g. desktops powered off regularly).";
  };

  ignoredPveGuests = mkOption {
    type = types.listOf types.str;
    default = [];
    description = "Proxmox guest IDs excluded from PVEGuestDown (e.g. `qemu/108`).";
  };

  wireguardPeers = mkOption {
    type = types.attrsOf (types.submodule {
      options = {
        interface = mkOption {
          type = types.str;
          default = "wg0";
          description = "WireGuard interface name.";
        };
        publicKey = mkOption {
          type = types.str;
          description = "WireGuard peer public key to monitor for stale/missing handshakes.";
        };
      };
    });
    default = {};
    description = "WireGuard peers alerted on when handshakes go stale or disappear.";
  };

  extraScrapeConfigs = mkOption {
    type = types.listOf types.attrs;
    default = [];
    description = "Additional Prometheus scrape_configs (e.g. remote host exporters).";
  };

  scrapeInterval = mkOption {
    type = types.str;
    default = "30s";
    description = "Default scrape interval.";
  };

  nodes = mkOption {
    type = types.attrsOf types.str;
    default = {};
    description = ''
      node_exporter targets, as `name = "host:port"`. The name becomes the
      `instance` label, so alerts read `servenix is not responding` instead of
      an IP address.
    '';
    example = ''
      {
        servenix = "127.0.0.1:9100";
        thinknix = "192.168.86.26:9100";
      }
    '';
  };

  proxmoxTargets = mkOption {
    type = types.attrsOf types.str;
    default = {};
    description = ''
      Proxmox VE nodes (`name = "host"`) polled by prometheus-pve-exporter and
      the backup/SMART textfile metric timers.
    '';
    example = lib.literalExpression ''{ pve = "192.168.86.4"; pvf = "192.168.86.13"; }'';
  };

  probes = mkOption {
    type = types.attrsOf (types.submodule {
      options = {
        url = mkOption {
          type = types.str;
          description = "URL the blackbox exporter probes.";
        };

        module = mkOption {
          type = types.enum ["http_2xx" "tcp_connect" "icmp" "dns_public" "dns_lan" "https_local_cert"];
          default = "http_2xx";
          description = "Blackbox probe module.";
        };
      };
    });
    default = {};
    description = ''
      End-to-end probes (HTTP status, latency, TLS expiry, ICMP, DNS). The
      attribute name becomes the `probe` label.
    '';
  };

  smokeping = {
    enable = mkBoolOption true "Probe WAN latency and packet loss with smokeping_prober.";

    hosts = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Hosts to ping continuously.";
    };

    pingInterval = mkOption {
      type = types.str;
      default = "60s";
      description = "Interval between pings.";
    };
  };

  snmp = {
    enable =
      mkBoolOption false
      "Enable SNMP exporter and scrape configured SNMP targets.";

    targets = mkOption {
      type = types.attrsOf (types.submodule {
        options = {
          address = mkOption {
            type = types.str;
            description = "Target IP or hostname.";
          };
          auth = mkOption {
            type = types.str;
            description = "SNMP auth profile name in snmp.yml.";
          };
          modules = mkOption {
            type = types.listOf types.str;
            description = "SNMP MIB modules to query.";
          };
        };
      });
      default = {};
      description = "SNMP devices to scrape.";
    };
  };

  ntfyTopic = mkOption {
    type = types.str;
    default = "alerts";
    description = "ntfy topic Alertmanager publishes to.";
  };

  ntfyUser = mkOption {
    type = types.str;
    default = "grafana";
    description = ''
      ntfy user Alertmanager authenticates as. Needs write access to
      `ntfyTopic` and its password in `ntfy-grafana-password`.
    '';
  };

  processExporter.enable =
    mkBoolOption true
    "Export per-process CPU/RAM for the native services on this host.";

  processExporter.names = mkOption {
    type = types.listOf types.attrs;
    default = [
      {
        name = "gitea";
        cmdline = ["gitea"];
      }
      {
        name = "immich";
        cmdline = ["immich"];
      }
      {
        name = "jellyfin";
        cmdline = ["jellyfin"];
      }
      {
        name = "nextcloud";
        cmdline = ["php-fpm"];
      }
      {
        name = "paperless";
        cmdline = ["paperless"];
      }
      {
        name = "actual";
        cmdline = ["actual"];
      }
      {
        name = "ntfy";
        cmdline = ["ntfy"];
      }
      {
        name = "kiwix";
        cmdline = ["kiwix"];
      }
      {
        name = "sonarr";
        cmdline = ["(?i)sonarr"];
      }
      {
        name = "radarr";
        cmdline = ["(?i)radarr"];
      }
      {
        name = "prowlarr";
        cmdline = ["(?i)prowlarr"];
      }
      {
        name = "bazarr";
        cmdline = ["(?i)bazarr"];
      }
      {
        name = "sabnzbd";
        cmdline = ["(?i)sabnzbd"];
      }
      {
        name = "seerr";
        cmdline = ["(?i)seerr"];
      }
      {
        name = "postgres";
        comm = ["postgres"];
      }
      {
        name = "caddy";
        comm = ["caddy"];
      }
      {
        name = "grafana";
        comm = ["grafana"];
      }
      {
        name = "prometheus";
        comm = ["prometheus"];
      }
    ];
    description = "process_exporter process groups.";
  };

  nvidiaGpu =
    mkBoolOption false
    "Export GPU utilisation/VRAM/temperature via nvidia-gpu-exporter (servenix only).";

  cadvisor =
    mkBoolOption true
    "Scrape the cAdvisor container on 127.0.0.1:8083 for Docker container metrics.";
}
