{
  config,
  lib,
  mylib,
  pkgs,
  username,
  ...
}: let
  port = mylib.ports.servenix.sabnzbd;
  ssdDir = "/home/${username}/ssd";
  ssdIncompleteDir = "${ssdDir}/sabnzbd-incomplete";
  ssdCompleteDir = "${ssdDir}/sabnzbd-complete";
  incompleteDir = "/var/cache/sabnzbd/incomplete";
  completeDir = "/var/cache/sabnzbd/complete";
in {
  imports = [./media-user.nix];

  # Backed up by systemmodules/restic (downloads live on the SSD / NFS, not here)
  systemmodules.restic.servicePaths = ["/var/lib/sabnzbd"];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.sabnzbd = {inherit port;};

  # sabnzbd's preStart runs replace-secret as the service user (`media`),
  # so these secrets must be owned by `media:media`.
  sops.secrets = {
    "sabnzbd-password" = {
      owner = "media";
      group = "media";
      mode = "0400";
    };
    "sabnzbd-api-key" = {
      owner = "media";
      group = "media";
      mode = "0400";
    };
    "sabnzbd-nzb-key" = {
      owner = "media";
      group = "media";
      mode = "0400";
    };
    "sabnzbd-easynews-username" = {
      owner = "media";
      group = "media";
      mode = "0400";
    };
    "sabnzbd-easynews-password" = {
      owner = "media";
      group = "media";
      mode = "0400";
    };
  };

  # /home/<user> is 0700, so sabnzbd cannot traverse it directly. Mirror the
  # Prometheus/Loki pattern: create the SSD backing dirs and mountpoints here,
  # then bind-mount them as root via systemd BindPaths below.
  systemd.tmpfiles.settings."10-sabnzbd" = {
    ${ssdIncompleteDir}.d = {
      user = "media";
      group = "media";
      mode = "0755";
    };
    ${ssdCompleteDir}.d = {
      user = "media";
      group = "media";
      mode = "0755";
    };
    "/var/cache/sabnzbd".d = {
      user = "media";
      group = "media";
      mode = "0755";
    };
    ${incompleteDir}.d = {
      user = "media";
      group = "media";
      mode = "0755";
    };
    ${completeDir}.d = {
      user = "media";
      group = "media";
      mode = "0755";
    };
  };

  services.sabnzbd = {
    enable = true;
    user = "media";
    group = "media";

    # SABnzbd insists on writing sabnzbd.ini on startup/shutdown and spams UI
    # errors when it's mode 0400. With allowConfigWrite = true, nixpkgs still
    # merges `settings` + `secretValues` *on top* of the on-disk file in
    # preStart, so everything declared below stays authoritative on every start.
    allowConfigWrite = true;

    secretValues = {
      "@sabnzbd_password@" = config.sops.secrets."sabnzbd-password".path;
      "@sabnzbd_api_key@" = config.sops.secrets."sabnzbd-api-key".path;
      "@sabnzbd_nzb_key@" = config.sops.secrets."sabnzbd-nzb-key".path;
      "@easynews_username@" = config.sops.secrets."sabnzbd-easynews-username".path;
      "@easynews_password@" = config.sops.secrets."sabnzbd-easynews-password".path;
    };

    settings = {
      misc = {
        config_conversion_version = 5;

        host = "127.0.0.1";
        inherit port;
        host_whitelist = ["sabnzbd.local.chriphost.gay"];
        inet_exposure = "none";
        html_login = true;

        username = "christoph";
        password = "@sabnzbd_password@";
        api_key = "@sabnzbd_api_key@";
        nzb_key = "@sabnzbd_nzb_key@";

        cache_limit = "1G";
        bandwidth_perc = 100;

        # Download + par2 + unpack stay on the local SSD (bind-mounted at
        # /var/cache/sabnzbd). Sonarr/Radarr share the same completeDir mount
        # and do a single sequential move to NFS, avoiding root-folder overlap.
        download_dir = incompleteDir;
        complete_dir = completeDir;
        admin_dir = "admin";
        log_dir = "logs";

        direct_unpack = false;
        direct_write = true;
        deobfuscate_final_filenames = true;
        pause_on_pwrar = true;
        fail_hopeless_jobs = true;
        fast_fail = true;
        folder_rename = true;
        safe_postproc = true;
        enable_par_cleanup = true;
        process_unpacked_par2 = true;
        enable_unrar = true;
        enable_7zip = true;
        enable_tar = true;
        enable_filejoin = true;
        enable_tsjoin = true;
        ipv6_servers = true;
      };

      servers."news.easynews.com" = {
        name = "news.easynews.com";
        displayname = "news.easynews.com";
        host = "news.easynews.com";
        port = 563;
        timeout = 60;
        username = "@easynews_username@";
        password = "@easynews_password@";
        # Combined from the two former instances (2 x 8)
        connections = 16;
        ssl = true;
        ssl_verify = "allow injection";
        enable = true;
        required = false;
        optional = false;
        priority = 0;
        pipelining_requests = true;
        expire_date = "";
      };

      categories = {
        "*" = {
          name = "*";
          order = 0;
          pp = 3;
          script = "None";
          dir = "";
          newzbin = "";
          priority = 0;
        };
        movies = {
          name = "movies";
          order = 1;
          pp = "";
          script = "Default";
          dir = "${completeDir}/movies";
          newzbin = "";
          priority = -100;
        };
        tv = {
          name = "tv";
          order = 2;
          pp = "";
          script = "Default";
          dir = "${completeDir}/tv";
          newzbin = "";
          priority = -100;
        };
        audio = {
          name = "audio";
          order = 3;
          pp = "";
          script = "Default";
          dir = "";
          newzbin = "";
          priority = -100;
        };
        software = {
          name = "software";
          order = 4;
          pp = "";
          script = "Default";
          dir = "";
          newzbin = "";
          priority = -100;
        };
      };
    };
  };

  systemd.services.sabnzbd = {
    # Create category subdirs inside the bind-mounted completeDir directly as
    # `media` (systemd-tmpfiles refuses unsafe path transitions under /home/<user>).
    preStart = lib.mkBefore ''
      ${pkgs.coreutils}/bin/mkdir -p ${completeDir}/movies ${completeDir}/tv
    '';

    unitConfig.RequiresMountsFor = [ssdDir];

    serviceConfig.BindPaths = [
      "${ssdIncompleteDir}:${incompleteDir}"
      "${ssdCompleteDir}:${completeDir}"
    ];
  };
}
