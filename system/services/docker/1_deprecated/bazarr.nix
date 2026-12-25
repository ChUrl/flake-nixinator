{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  bazarrVersion = "1.6.2";
  port = mylib.ports.servenix.bazarr;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.bazarr = {inherit port;};

  virtualisation.oci-containers.containers = {
    bazarr = {
      image = "linuxserver/bazarr:${bazarrVersion}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:6767"];

      volumes = [
        "/media/Movie:/media/movies"
        "/media/Show:/media/shows"

        "bazarr_config:/config"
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
