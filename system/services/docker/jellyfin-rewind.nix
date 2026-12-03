{
  mylib,
  ...
}: let
  version = "latest";
  port = mylib.ports.servenix.jellyfinRewind;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.rewind = {
    inherit port;
    aliases = ["rewind.vps.chriphost.gay"];
  };

  virtualisation.oci-containers.containers = {
    jellyfin-rewind = {
      # Pulled via the public registry name because servenix uses public DNS
      # (8.8.8.8) and cannot resolve *.local.chriphost.gay.
      image = "gitea.vps.chriphost.gay/christoph/jellyfin-rewind:${version}";
      autoStart = true;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:80"];

      volumes = [];

      environment = {
        TZ = "Europe/Berlin";
      };

      extraOptions = [
        "--net=behind-nginx"
      ];
    };
  };
}
