{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  sabnzbdVersion = "5.1.3";
  port = mylib.ports.servenix.sabnzbdMovies;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.sabnzbd-movies = {inherit port;};

  virtualisation.oci-containers.containers = {
    sabnzbd-movies = {
      image = "linuxserver/sabnzbd:${sabnzbdVersion}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = [
        # NOTE: On initial start, the gui won't be reachable via reverse proxy,
        #       because the hostname has to be whitelisted.
        #       Edit the "sabnzbd.ini" in the docker volume and add the reverse-proxy address
        #       to the host_whitelist variable.
        "127.0.0.1:${toString port}:8080"
      ];

      volumes = [
        "/media/Movie/.sabnzbd:/media/movies/incomplete"
        "/media/Movie/.sabnzbd-complete:/media/movies/complete"

        "sabnzbd-movies_config:/config"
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
