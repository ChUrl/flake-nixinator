{
  mylib,
  ...
}: let
  f10Version = "latest";
  port = mylib.ports.servenix.formula10;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.f10 = {
    inherit port;
    aliases = ["f10.vps.chriphost.gay"];
  };

  virtualisation.oci-containers.containers = {
    formula10 = {
      image = "gitea.vps.chriphost.gay/christoph/formula10:${f10Version}";
      autoStart = true;

      dependsOn = [];

      ports = ["127.0.0.1:${toString port}:5000"];

      volumes = [
        "formula10_data:/app/instance"
        "formula10_cache:/cache"
      ];

      environment = {
        TZ = "Europe/Berlin";
      };

      extraOptions = [
        "--init" # Make an init process take up PID 1, to make python receive the SIGTERM
        "--net=behind-nginx"
      ];
    };
  };
}
