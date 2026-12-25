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

    # My own services
    ../services/docker/heidi.nix
    ../services/docker/mao.nix
    ../services/docker/formula10.nix
    ../services/docker/formula11.nix
    ../services/docker/formula12.nix

    # General services
    ../services/nixos/actual.nix
    ../services/nixos/atuin.nix
    (import ../services/docker/arcane-agent.nix {
      tokenSecret = "arcane-agent-key";
      network = "behind-nginx";
      backupsPath = "/media/Arcane";
    })
    ../services/nixos/bazarr.nix
    ../services/docker/bento_pdf.nix
    ../services/docker/cadvisor.nix
    ../services/nixos/ente-db.nix
    ../services/docker/ente.nix
    ../services/docker/euro-office.nix
    ../services/docker/fileflows.nix
    ../services/nixos/gitea.nix
    ../services/nixos/gitea-runner.nix
    ../services/nixos/immich.nix
    ../services/nixos/jellyfin.nix
    ../services/docker/jellyfin-rewind.nix
    ../services/nixos/kiwix.nix
    ../services/nixos/mailpit.nix
    ../services/nixos/nextcloud.nix
    ../services/nixos/ntfy.nix
    ../services/nixos/paperless.nix
    ../services/nixos/prowlarr.nix
    ../services/nixos/radarr.nix
    ../services/nixos/sabnzbd.nix
    ../services/docker/scanopy.nix
    ../services/nixos/seerr.nix
    ../services/nixos/sonarr.nix
    ../services/docker/solidtime.nix
    ../services/docker/tinymediamanager.nix
  ];

  networking.tempAddresses = "disabled";

  services.postgresql = {
    package = pkgs.postgresql_17;

    # The shared instance now serves gitea, paperless, immich and nextcloud.
    # 256MB (the default) is too small: Nextcloud's admin check reported an
    # 87% buffer cache hit ratio.
    settings = {
      shared_buffers = "4GB";
      effective_cache_size = "12GB";

      # Stock autovacuum (naptime 60s, vacuum_scale_factor 0.2, cost_limit 200)
      # cannot keep up with the oc_filecache churn of a sync that touches
      # hundreds of thousands of files: Nextcloud's admin check reported 158k
      # dead tuples on a single table.
      autovacuum_naptime = "30s";
      autovacuum_vacuum_scale_factor = "0.02";
      autovacuum_analyze_scale_factor = "0.01";
      autovacuum_vacuum_cost_limit = "2000";
      autovacuum_work_mem = "256MB";

      # Autovacuum, VACUUM and index builds on a table this large.
      maintenance_work_mem = "512MB";

      # The data disk is an SSD; the 4.0 default makes the planner prefer
      # sequential scans over the indexes used by the filecache lookups.
      random_page_cost = "1.1";
      effective_io_concurrency = "200";

      # Nextcloud issues a lot of small sorts and joins; 4MB is tight.
      work_mem = "16MB";

      # Fewer forced checkpoints while a bulk sync is writing, which otherwise
      # shows up as stalls in the middle of an upload.
      max_wal_size = "4GB";
      checkpoint_completion_target = "0.9";
    };
  };

  systemmodules = {
    remote-build.enable = true;

    monitoring-agent = {
      listenAddress = "127.0.0.1";
      logs = {
        lokiUrl = "http://127.0.0.1:${toString mylib.ports.servenix.loki}";
        docker = true;
      };
    };

    monitoring = {
      enable = true;

      # node_exporter targets. PVE/PVF need `prometheus-node-exporter`
      # installed on the Debian host; nixinator is a desktop and is excluded
      # from the "host down" alert.
      nodes = let
        p = toString mylib.ports.common.nodeExporter;
      in {
        servenix = "127.0.0.1:${p}";
        thinknix = "192.168.86.26:${p}";
        nixinator = "192.168.86.50:${p}";
        vps = "10.10.10.1:${p}";
        pve = "192.168.86.4:${p}";
        pvf = "192.168.86.13:${p}";
      };

      # Polled through prometheus-pve-exporter (API token, not SSH). Both
      # nodes belong to the same cluster ("clusterio"), so one token created
      # with `pveum` on either node authenticates against both.
      proxmoxTargets = {
        pve = "192.168.86.4";
        pvf = "192.168.86.13";
      };

      # Keep the growing TSDB and Loki logs off the root filesystem (the `ssd`
      # mount in hardware-configuration.nix).
      prometheusDataDir = "/home/${username}/ssd/prometheus";
      lokiDataDir = "/home/${username}/ssd/loki";
      lokiAllowedSources = ["192.168.86.26" "192.168.86.50" "10.10.10.1"];

      ephemeralNodes = ["nixinator"];
      ignoredPveGuests = ["qemu/108"];
      wireguardPeers.OPNsense = {
        interface = "wg0";
        publicKey = "bsvabi6V4XZx7ZS/53Tai0s1n0Tf/6KRvMn+9yNnymY=";
      };

      nvidiaGpu = true;

      extraScrapeConfigs = [
        {
          job_name = "vps-wireguard";
          static_configs = [{targets = ["10.10.10.1:${toString mylib.ports.vps.wireguardExporter}"];}];
        }
        {
          job_name = "vps-fail2ban";
          static_configs = [{targets = ["10.10.10.1:${toString mylib.ports.vps.fail2banExporter}"];}];
        }
        {
          job_name = "caddy-thinknix";
          static_configs = [{targets = ["192.168.86.26:${toString mylib.ports.thinknix.caddyMetrics}"];}];
        }
        {
          job_name = "caddy-vps";
          static_configs = [{targets = ["10.10.10.1:${toString mylib.ports.vps.caddyMetrics}"];}];
        }
        {
          job_name = "nixinator-smart";
          static_configs = [{targets = ["192.168.86.50:${toString mylib.ports.nixinator.smartctlExporter}"];}];
        }
        {
          # Desktop GPU; intentionally not in the ExporterDown alert because the
          # machine is regularly powered off.
          job_name = "nvidia-nixinator";
          static_configs = [{targets = ["192.168.86.50:${toString mylib.ports.nixinator.nvidiaGpuExporter}"];}];
        }
      ];

      smokeping = {
        enable = true;
        hosts = ["1.1.1.1" "8.8.8.8" "192.168.86.5" "2.31.177.253"];
        pingInterval = "60s";
      };

      snmp = {
        enable = true;
        targets = {
          opnsense = {
            address = "192.168.86.5";
            auth = "opnsense";
            modules = ["if_mib" "hrSystem" "hrStorage" "ucd_memory" "ucd_system_stats" "system"];
          };
          synology = {
            address = "192.168.86.15";
            auth = "synology";
            modules = ["synology" "if_mib" "hrSystem" "hrStorage" "ucd_memory" "ucd_system_stats" "ucd_la_table" "system"];
          };
          truenas = {
            address = "192.168.86.20";
            auth = "truenas";
            modules = ["if_mib" "hrSystem" "hrStorage" "ucd_memory" "ucd_system_stats" "system"];
          };
        };
      };

      # End-to-end checks. The public names exercise VPS -> WireGuard ->
      # thinknix -> servenix; Grafana itself is checked locally because
      # servenix uses public DNS and cannot resolve *.local.chriphost.gay.
      probes = {
        status = {url = "https://status.vps.chriphost.gay";};
        gitea = {url = "https://gitea.vps.chriphost.gay";};
        immich = {url = "https://immich.vps.chriphost.gay";};
        jellyfin = {url = "https://jellyfin.vps.chriphost.gay";};
        rewind = {url = "https://rewind.vps.chriphost.gay";};
        nextcloud = {url = "https://nextcloud.vps.chriphost.gay";};
        office = {url = "https://office.vps.chriphost.gay/healthcheck";};
        paperless = {url = "https://paperless.vps.chriphost.gay";};
        ntfy = {url = "https://ntfy.vps.chriphost.gay";};
        time = {url = "https://time.vps.chriphost.gay";};
        f10 = {url = "https://f10.vps.chriphost.gay";};
        f11 = {url = "https://f11.vps.chriphost.gay";};
        f12 = {url = "https://f12.vps.chriphost.gay";};
        f11pb = {url = "https://f11pb.vps.chriphost.gay/api/health";};
        f12pb = {url = "https://f12pb.vps.chriphost.gay/api/health";};
        grafana = {url = "http://127.0.0.1:${toString mylib.ports.servenix.grafana}/api/health";};

        # LAN-only services are probed locally instead of through a public name.
        atuin = {url = "http://127.0.0.1:${toString mylib.ports.servenix.atuin}/healthz";};
        scanopy = {url = "http://127.0.0.1:${toString mylib.ports.servenix.scanopy}/api/health";};

        # WAN / LAN / DNS
        gateway = {
          url = "192.168.86.5";
          module = "icmp";
        };
        cloudflare = {
          url = "1.1.1.1";
          module = "icmp";
        };
        google = {
          url = "8.8.8.8";
          module = "icmp";
        };
        vps-ping = {
          url = "2.31.177.253";
          module = "icmp";
        };
        dns-public = {
          url = "1.1.1.1:${toString mylib.ports.common.dns}";
          module = "dns_public";
        };
        dns-lan = {
          url = "192.168.86.26:${toString mylib.ports.thinknix.dns}";
          module = "dns_lan";
        };

        # Local wildcard certificate, via thinknix with SNI/Host override
        local-cert = {
          url = "https://192.168.86.26";
          module = "https_local_cert";
        };
      };
    };

    caddy = {
      enable = true;

      # Thinknix terminates TLS and forwards plain HTTP here.
      # The port stays non-standard, so neither host depends on the
      # other's cutover.
      httpPort = mylib.ports.servenix.caddyHttp;
      httpsPort = null;
      autoHttps = false;
      trustedProxies = ["192.168.86.26/32" "fd00::1a/128"];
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

      # The services declare their own state directories
      # (systemmodules.restic.servicePaths). Only what restic produces itself is
      # listed here.
      paths = [
        # Live databases are dumped in prepareCommand instead
        "/var/backup"
      ];

      extraBackupArgs = [
        "--exclude-caches"
        "--cleanup-cache"
      ];

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 3"
      ];

      prepareCommand = ''
        ${pkgs.coreutils}/bin/mkdir -p /var/backup

        # Native services on the shared PostgreSQL instance
        ${pkgs.util-linux}/bin/runuser -u postgres -- \
          ${config.services.postgresql.finalPackage}/bin/pg_dumpall \
          > /var/backup/postgres.sql.tmp \
          && ${pkgs.coreutils}/bin/mv /var/backup/postgres.sql.tmp /var/backup/postgres.sql

        # Crash-consistent snapshots of live SQLite databases
        dump_sqlite() {
          name="$1"
          db="$2"
          if [ -f "$db" ]; then
            ${pkgs.sqlite}/bin/sqlite3 "$db" ".backup '/var/backup/$name.sqlite.tmp'" \
              && ${pkgs.coreutils}/bin/mv "/var/backup/$name.sqlite.tmp" "/var/backup/$name.sqlite" \
              || echo "WARNING: sqlite backup of $name ($db) failed" >&2
          fi
        }

        dump_sqlite grafana /var/lib/grafana/data/grafana.db
        dump_sqlite mailpit /var/lib/mailpit/mailpit.db
        dump_sqlite ntfy-user /var/lib/ntfy-sh/user.db
        dump_sqlite ntfy-cache /var/lib/ntfy-sh/cache-file.db
        dump_sqlite actual /var/lib/actual/account.sqlite
        dump_sqlite sonarr /var/lib/sonarr/sonarr.db
        dump_sqlite radarr /var/lib/radarr/radarr.db
        dump_sqlite prowlarr /var/lib/private/prowlarr/prowlarr.db
        dump_sqlite bazarr /var/lib/bazarr/db/bazarr.db
        dump_sqlite seerr /var/lib/private/seerr/db/db.sqlite3
      '';

      # Cleanup the prepare
      cleanupCommand = "${pkgs.coreutils}/bin/rm -rf /var/backup/*";
    };

    network = {
      useNetworkManager = false;
      networks = {
        "10-ether-1G" = mylib.networking.mkStaticSystemdNetwork {
          interface = "ens18";
          ips = ["192.168.86.25/24"];
          routers = ["192.168.86.5"]; # Don't add IPv6 gateway, rely on router advertisement instead
          nameservers = ["8.8.8.8" "8.8.4.4" "2001:4860:4860::8888" "2001:4860:4860::8844"]; # NOTE: Use reliable DNS for servers instead of 192.168.86.26
          routable = true;
          privacy = "no";
          extraAddresses = ["fd00::19/64"]; # IPv6 ULA — declared without creating a route
        };
      };

      # NOTE: Streams: Ports have to be opened in the VPS firewall +
      #       VPS UFW and bound in the VPS Nginx compose file.

      # The SSH port is opened by the ssh systemmodule, the Caddy ports by the
      # caddy systemmodule and the service ports (e.g. gitea's SSH port) by the
      # service modules
      allowedTCPPorts = [];

      allowedUDPPorts = [];
    };
  };

  # List services that you want to enable:
  # Keep the nvidia device nodes (/dev/nvidia0, nvidiactl, …) present so the
  # jellyfin service can be granted access to them for NVENC.
  hardware.nvidia.nvidiaPersistenced = true;

  services = {
    # Every service declares its own vhost (systemmodules.caddy.vhosts).
    # Thinknix terminates TLS and is the only client of this host: it forwards
    # requests over plain HTTP on the LAN, so no certificates are needed here.
    caddy.virtualHosts = {
      # Catch-all: an unknown Host header gets a clear 404 instead of the
      # empty 200 Caddy returns otherwise, which looked like a blank page.
      ":${toString mylib.ports.servenix.caddyHttp}" = {
        extraConfig = ''respond "no vhost for this host" 404'';
      };
    };

    # Configure keymap in X11
    xserver = {
      xkb.layout = "us";
      xkb.variant = "altgr-intl";
      videoDrivers = ["nvidia"];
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
