{
  config,
  lib,
  mylib,
  pkgs,
  hostname,
  ...
}: let
  cfg = config.systemmodules.monitoring-agent;

  alloyConfig = ''
    loki.relabel "journal" {
      forward_to = []

      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }

      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "level"
      }
    }

    loki.source.journal "journal" {
      forward_to    = [loki.write.default.receiver]
      relabel_rules = loki.relabel.journal.rules
      labels = {
        "host" = "${hostname}",
      }
    }

    ${
      lib.optionalString cfg.logs.docker ''
        discovery.docker "containers" {
          host = "unix:///var/run/docker.sock"
        }

        discovery.relabel "containers" {
          targets = discovery.docker.containers.targets

          rule {
            source_labels = ["__meta_docker_container_name"]
            target_label  = "container"
            regex         = "/(.*)"
          }

          rule {
            target_label = "host"
            replacement  = "${hostname}"
          }
        }

        loki.source.docker "containers" {
          host       = "unix:///var/run/docker.sock"
          targets    = discovery.relabel.containers.output
          forward_to = [loki.write.default.receiver]
        }
      ''
    }

    loki.write "default" {
      endpoint {
        url = "${cfg.logs.lokiUrl}/loki/api/v1/push"
      }
    }
  '';
in {
  options.systemmodules.monitoring-agent = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf cfg.enable {
    services.prometheus.exporters.node = {
      enable = true;

      inherit (cfg) listenAddress port;

      # systemd: unit state/failed units, processes: process counts,
      # textfile: metrics written by other services (e.g. backup timestamps).
      enabledCollectors = ["systemd" "processes" "textfile"];
      extraFlags = [
        "--collector.textfile.directory=${cfg.textfileDirectory}"
      ];
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.textfileDirectory} 0755 root root -"
    ];

    # Kept across reboots on hosts that use impermanence (nixinator).
    systemmodules.impermanence.directories = [
      (builtins.dirOf cfg.textfileDirectory)
    ];

    networking.firewall.extraInputRules = lib.mkIf (cfg.listenAddress != "127.0.0.1") ''
      ip saddr { ${lib.concatStringsSep ", " cfg.scrapeSources} } tcp dport ${toString cfg.port} accept
    '';

    services.alloy = lib.mkIf cfg.logs.enable {
      enable = true;
      extraFlags = ["--disable-reporting"];
    };

    environment.etc."alloy/config.alloy" = lib.mkIf cfg.logs.enable {
      text = alloyConfig;
    };

    # The Docker log collector needs read access to the Docker socket.
    systemd.services.alloy.serviceConfig.SupplementaryGroups =
      lib.mkIf cfg.logs.docker (lib.mkAfter ["docker"]);
  };
}
