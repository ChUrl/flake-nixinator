{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  radarrVersion = "6.4.4";
  port = mylib.ports.servenix.radarr;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.radarr = {inherit port;};

  virtualisation.oci-containers.containers = {
    radarr = {
      image = "linuxserver/radarr:${radarrVersion}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:7878"];

      volumes = [
        # Single mount so .sabnzbd-complete -> library moves are atomic renames.
        "/media/Movie:/media/movies"

        "radarr_config:/config"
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
