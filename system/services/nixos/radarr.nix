{
  config,
  mylib,
  username,
  ...
}: let
  port = mylib.ports.servenix.radarr;
  dataDir = "/var/lib/radarr";
in {
  imports = [./media-user.nix];

  # Backed up by systemmodules/restic (SQLite DB is also dumped in servenix prepareCommand)
  systemmodules.restic.servicePaths = [dataDir];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.radarr = {inherit port;};

  sops.secrets."radarr-api-key" = {};

  sops.templates."radarr.env" = {
    mode = "0400";
    content = ''
      RADARR__AUTH__APIKEY=${config.sops.placeholder."radarr-api-key"}
    '';
  };

  services.radarr = {
    enable = true;
    user = "media";
    group = "media";
    inherit dataDir;

    environmentFiles = [config.sops.templates."radarr.env".path];

    settings = {
      app = {
        instancename = "Radarr";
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

  systemd.services.radarr = {
    unitConfig.RequiresMountsFor = ["/home/${username}/ssd" "/media/Movie"];
    # Expose SABnzbd's SSD complete dir outside /home without disabling ProtectHome
    serviceConfig.BindPaths = ["/home/${username}/ssd/sabnzbd-complete:/var/cache/sabnzbd/complete"];
  };
}
