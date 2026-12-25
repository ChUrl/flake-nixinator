{
  mylib,
  config,
  lib,
  pkgs,
  ...
}: let
  version = "26.10";
  port = mylib.ports.servenix.fileflows;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.fileflows = {inherit port;};

  virtualisation.oci-containers.containers = {
    fileflows = {
      image = "revenz/fileflows:${version}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:5000"];

      volumes = [
        "fileflows_temp:/temp"
        "fileflows_data:/app/Data"
        "fileflows_logs:/app/Logs"

        "/media/Movie:/media/movies"
        "/media/Show:/media/tvshows"
        "/media/MusicVideos:/media/musicvideos"

        "/var/run/docker.sock:/var/run/docker.sock:ro"
      ];

      environment = {
        PUID = "3000";
        PGID = "3000";
        TZ = "Europe/Berlin";
      };

      extraOptions = [
        # Docker API access via the socket is enough; the GPU comes from CDI.
        "--device=nvidia.com/gpu=all"
        "--net=behind-nginx"
        # servenix uses public DNS, so *.local.chriphost.gay won't resolve inside
        # this container. Pointing these at thinknix (192.168.86.26) lets both
        # this server and nixinator's fileflows-node share the exact same HTTPS
        # URLs in the Radarr/Sonarr/Jellyfin plugins.
        "--add-host=radarr.local.chriphost.gay:192.168.86.26"
        "--add-host=sonarr.local.chriphost.gay:192.168.86.26"
        "--add-host=jellyfin.local.chriphost.gay:192.168.86.26"
      ];
    };
  };
}
