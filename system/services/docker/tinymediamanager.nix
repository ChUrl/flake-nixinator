{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  version = "5.3.4";
  port = mylib.ports.servenix.tinymediamanager;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.tmm = {inherit port;};

  virtualisation.oci-containers.containers = {
    tinymediamanager = {
      image = "tinymediamanager/tinymediamanager:${version}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:4000"];

      volumes = [
        "tinymediamanager_data:/data"

        "/media/Show:/media/tvshows"
        "/media/Movie:/media/movies"
        "/media/MusicVideos:/media/musicvideos"
      ];

      environment = {
        PUID = "3000";
        PGID = "3000";
        TZ = "Europe/Berlin";

        USER_ID = "3000";
        GROUP_ID = "3000";
        ALLOW_DIRECT_VNC = "false";
        LC_ALL = "en_US.UTF-8"; # force UTF8
        LANG = "en_US.UTF-8"; # force UTF8
      };

      extraOptions = [
        # "--privileged"
        # "--device=nvidia.com/gpu=all"
        "--net=behind-nginx"
      ];
    };
  };
}
