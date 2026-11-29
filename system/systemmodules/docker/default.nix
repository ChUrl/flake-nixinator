{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.systemmodules) docker;
in {
  options.systemmodules.docker = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf docker.enable {
    # Registry login used by all oci-containers (see mylib.containers.mkDockerLogin)
    sops.secrets."docker-password" = {};

    # Container images/volumes and the docker CLI state in the user's home
    systemmodules.impermanence = {
      directories = [
        "/var/lib/containers"
        "/var/lib/docker"
      ];

      userDirectories = [
        ".docker"
        ".local/share/docker"
      ];
    };

    # Backed up by systemmodules/restic
    systemmodules.restic.servicePaths = ["/var/lib/docker/volumes"];

    environment.variables = lib.mkMerge [
      (lib.mkIf ((!docker.podman) && docker.docker.buildkit) {
        DOCKER_BUILDKIT = 1;
      })
    ];

    # Containers reach the host services they need through explicit
    # `iifname "br-*"` rules in the service modules (postgres 5432,
    # mailpit 1025, gitea 3000), so no interface is trusted wholesale.

    # Needed for default bridge network to automatically work
    boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
    boot.kernel.sysctl."net.ipv6.conf.all.forwarding" = 1;

    virtualisation = {
      docker = {
        enable = !docker.podman;
        autoPrune.enable = true;

        extraPackages = with pkgs; [docker-compose];

        # TODO: Rootless docker has no internet?
        rootless = {
          enable = docker.docker.rootless;
          setSocketVariable = true;
        };

        daemon.settings = {
          # Enables IPv6 for all networks by default and sets the subnet for the bridge.
          # We don't need the bridge network and only have 4 IPv6 prefixes, so leave this off.
          # ipv6 = true;
          # fixed-cidr-v6 = "fd00::/80";

          live-restore = true;

          dns = [
            "8.8.8.8"
            "2001:4860:4860::8888"

            # "127.0.0.1"
            # "192.168.86.25"
          ];

          # NOTE: Don't put an unauthenticated TCP listener here
          hosts = [
            "unix:///var/run/docker.sock"
          ];
        };
      };

      podman = {
        enable = docker.podman;
        autoPrune.enable = true;
        dockerCompat = true;
        dockerSocket.enable = true;
        defaultNetwork.settings.dns_enabled = true;

        extraPackages = with pkgs; [podman-compose];
      };

      oci-containers.backend =
        if docker.podman
        then "podman"
        else "docker"; # "docker" or "podman"
    };

    systemd.services = let
      cli =
        if docker.podman
        then "${config.virtualisation.podman.package}/bin/podman"
        else "${config.virtualisation.docker.package}/bin/docker";

      mkDockerNetwork = options:
        builtins.concatStringsSep "\n" [
          # Make sure to return true on fail to not crash
          ''
            if ! ${cli} network inspect ${options.name} >/dev/null 2>&1; then
          ''

          (builtins.concatStringsSep " " [
            "${cli} network create"

            # Disable masquerading
            (lib.optionalString
              options.disable_masquerade
              ''-o "com.docker.network.bridge.enable_ip_masquerade"="false"'')

            # Enable ipv6
            (lib.optionalString
              options.ipv6.enable
              "--ipv6")
            (lib.optionalString
              (!(builtins.isNull options.ipv6.gateway))
              ''--gateway="${options.ipv6.gateway}"'')
            (lib.optionalString
              (!(builtins.isNull options.ipv6.subnet))
              ''--subnet="${options.ipv6.subnet}"'')

            "${options.name}"
          ])

          ''
            else
              echo "Network ${options.name} already exists!"
            fi
          ''
        ];

      mkPodmanNetwork = options:
        builtins.concatStringsSep "\n" [
          ''
            echo "Can't create Podman networks (yet)!"
          ''
        ];

      mkSystemdNetworkService = options: let
        toolName =
          if docker.podman
          then "podman"
          else "docker";
      in {
        "${toolName}-create-${options.name}-network" = {
          description = "Creates the ${toolName} network \"${options.name}\"";
          after = ["network.target" "${toolName}.service"];
          requires = ["${toolName}.service"];
          wantedBy = ["multi-user.target"];

          serviceConfig.Type = "oneshot";
          script =
            if docker.podman
            then (mkPodmanNetwork options)
            else (mkDockerNetwork options);
        };
      };
    in
      lib.mkMerge (builtins.map mkSystemdNetworkService docker.networks);
  };
}
