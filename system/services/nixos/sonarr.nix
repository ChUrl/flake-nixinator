{
  config,
  mylib,
  username,
  ...
}: let
  port = mylib.ports.servenix.sonarr;
  dataDir = "/var/lib/sonarr";
in {
  imports = [./media-user.nix];

  # Backed up by systemmodules/restic (SQLite DB is also dumped in servenix prepareCommand)
  systemmodules.restic.servicePaths = [dataDir];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.sonarr = {inherit port;};

  sops.secrets."sonarr-api-key" = {};

  sops.templates."sonarr.env" = {
    mode = "0400";
    content = ''
      SONARR__AUTH__APIKEY=${config.sops.placeholder."sonarr-api-key"}
    '';
  };

  # The nixpkgs sonarr module only sets StateDirectory when dataDir is the
  # legacy `/var/lib/sonarr/.config/NzbDrone` path.
  systemd.tmpfiles.settings."10-sonarr".${dataDir}.d = {
    user = "media";
    group = "media";
    mode = "0700";
  };

  services.sonarr = {
    enable = true;
    user = "media";
    group = "media";
    inherit dataDir;

    environmentFiles = [config.sops.templates."sonarr.env".path];

    settings = {
      app = {
        instancename = "Sonarr";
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

  systemd.services.sonarr = {
    unitConfig.RequiresMountsFor = ["/home/${username}/ssd" "/media/Show"];
    # Expose SABnzbd's SSD complete dir outside /home without disabling ProtectHome
    serviceConfig.BindPaths = ["/home/${username}/ssd/sabnzbd-complete:/var/cache/sabnzbd/complete"];
  };
}
