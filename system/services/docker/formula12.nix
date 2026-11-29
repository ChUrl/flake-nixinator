{
  mylib,
  ...
}: let
  pocketbaseVersion = "0.33.0";
  f12Version = "latest";
  webPort = mylib.ports.servenix.formula12Web;
  pbPort = mylib.ports.servenix.formula12Pb;
in {
  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts = {
    f12 = {
      port = webPort;
      aliases = ["f12.vps.chriphost.gay"];
    };

    f12pb = {
      port = pbPort;
      aliases = ["f12pb.vps.chriphost.gay"];
    };
  };

  virtualisation.oci-containers.containers = {
    formula12_pocketbase = {
      image = "gitea.vps.chriphost.gay/christoph/pocketbase:${pocketbaseVersion}";
      autoStart = true;

      dependsOn = [];

      ports = ["127.0.0.1:${toString pbPort}:8080"];

      volumes = [
        "formula12_pb_data:/pb/pb_data"
      ];

      environment = {};

      extraOptions = [
        "--net=behind-nginx"
      ];
    };

    formula12 = {
      image = "gitea.vps.chriphost.gay/christoph/formula12:${f12Version}";
      autoStart = true;

      dependsOn = [
        "formula12_pocketbase"
      ];

      ports = [
        "127.0.0.1:${toString webPort}:3000"
      ];

      volumes = [];

      environment = {
        # PB_PROTOCOL="http";
        # PB_HOST="formula11_pocketbase";
        # PB_PORT="8000";

        # PB_PROTOCOL="https";
        # PB_URL="f11pb.vps.chriphost.gay";

        PUBLIC_PBURL = "https://f12pb.vps.chriphost.gay";

        # Required by SvelteKit to prevent cross-site POST errors
        ORIGIN = "https://f12.vps.chriphost.gay";
      };

      extraOptions = [
        "--net=behind-nginx"
      ];
    };
  };
}
