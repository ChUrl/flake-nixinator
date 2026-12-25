{
  config,
  mylib,
  ...
}: let
  port = mylib.ports.servenix.prowlarr;
in {
  # Prowlarr uses DynamicUser=true, so StateDirectory lives under /var/lib/private/prowlarr
  # (/var/lib/prowlarr is a symlink, which restic does not follow).
  systemmodules.restic.servicePaths = ["/var/lib/private/prowlarr"];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.prowlarr = {inherit port;};

  sops.secrets."prowlarr-api-key" = {};

  sops.templates."prowlarr.env" = {
    mode = "0400";
    content = ''
      PROWLARR__AUTH__APIKEY=${config.sops.placeholder."prowlarr-api-key"}
    '';
  };

  services.prowlarr = {
    enable = true;

    environmentFiles = [config.sops.templates."prowlarr.env".path];

    settings = {
      app = {
        instancename = "Prowlarr";
        launchbrowser = false;
      };
      server = {
        bindaddress = "127.0.0.1";
        inherit port;
        enablessl = false;
        urlbase = "";
      };
      auth = {
        method = "Forms";
        required = "Enabled";
      };
      log = {
        level = "info";
        analyticsEnabled = false;
      };
    };
  };
}
