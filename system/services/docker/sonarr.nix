{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  sonarrVersion = "4.0.20";
  port = mylib.ports.servenix.sonarr;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.sonarr = {inherit port;};

  virtualisation.oci-containers.containers = {
    sonarr = {
      image = "linuxserver/sonarr:${sonarrVersion}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:8989"];

      volumes = [
        # Single mount so .sabnzbd-complete -> library moves are atomic renames.
        "/media/Show:/media/shows"

        "sonarr_config:/config"
      ];

      environment = {
        PUID = "3000";
        PGID = "3000";
        TZ = "Europe/Berlin";
      };

      extraOptions = [
        # "--privileged"
        # "--device=nvidia.com/gpu=all"
        "--net=behind-nginx"
      ];
    };
  };
}
