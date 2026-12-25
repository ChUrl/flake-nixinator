{
  config,
  mylib,
  ...
}: let
  ports = mylib.ports.servenix;
  port = ports.bazarr;
  dataDir = "/var/lib/bazarr";
in {
  imports = [./media-user.nix];

  # Backed up by systemmodules/restic (SQLite DB is also dumped in servenix prepareCommand)
  systemmodules.restic.servicePaths = [dataDir];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.bazarr = {inherit port;};

  # Loaded via systemd LoadCredential= (read as root before dropping privileges),
  # so default root ownership is sufficient.
  sops.secrets = {
    "bazarr-api-key" = {};
    "bazarr-flask-secret-key" = {};
    "bazarr-opensubtitles-password" = {};
    "jellyfin-api-key" = {};
    "sonarr-api-key" = {};
    "radarr-api-key" = {};
  };

  services.bazarr = {
    enable = true;
    user = "media";
    group = "media";
    inherit dataDir;

    settings = {
      analytics.enabled = false;

      auth = {
        apikey._secret = config.sops.secrets."bazarr-api-key".path;
        type = null;
      };

      backup = {
        day = 6;
        folder = "${dataDir}/backup";
        frequency = "Weekly";
        hour = 3;
        retention = 31;
      };

      general = {
        ip = "127.0.0.1";
        inherit port;
        base_url = "";
        allowed_hosts = ["bazarr.local.chriphost.gay"];
        trusted_proxy = ["127.0.0.1" "192.168.86.26"];
        instance_name = "Bazarr";
        flask_secret_key._secret = config.sops.secrets."bazarr-flask-secret-key".path;

        enabled_providers = ["opensubtitlescom"];

        adaptive_searching = true;
        adaptive_searching_delay = "3w";
        adaptive_searching_delta = "1w";
        concurrent_jobs = 4;
        days_to_upgrade_subs = 7;
        embedded_subs_show_desired = true;
        embedded_subtitles_parser = "ffprobe";
        minimum_score = 90;
        minimum_score_movie = 70;
        movie_default_enabled = true;
        movie_default_profile = 1;
        serie_default_enabled = true;
        serie_default_profile = 1;
        multithreading = true;

        # Native services all see the same host paths (/media/Movie, /media/Show)
        path_mappings = [];
        path_mappings_movie = [];

        subfolder = "current";
        theme = "auto";
        upgrade_frequency = 12;
        upgrade_manual = true;
        upgrade_subs = true;
        use_embedded_subs = true;
        use_jellyfin = true;
        use_radarr = true;
        use_sonarr = true;
        use_scenename = true;
        utf8_encode = true;
        wanted_search_frequency = 6;
        wanted_search_frequency_movie = 6;
      };

      opensubtitlescom = {
        username = "chriphost";
        password._secret = config.sops.secrets."bazarr-opensubtitles-password".path;
        use_hash = true;
        include_ai_translated = false;
        include_machine_translated = false;
      };

      jellyfin = {
        url = "http://127.0.0.1:${toString ports.jellyfin}";
        apikey._secret = config.sops.secrets."jellyfin-api-key".path;
        movie_library = ["Movies"];
        movie_library_ids = ["f137a2dd21bbc1b99aa5c0f6bf02a805"];
        series_library = ["Shows"];
        series_library_ids = ["a656b907eb3a73532e40e44b968d0225"];
        update_movie_library = true;
        update_series_library = true;
        refresh_method = "immediate";
      };

      radarr = {
        ip = "127.0.0.1";
        port = ports.radarr;
        base_url = "";
        ssl = false;
        apikey._secret = config.sops.secrets."radarr-api-key".path;
        only_monitored = true;
        sync_only_monitored_movies = true;
        movies_sync = 60;
        movies_sync_on_live = true;
        full_update = "Daily";
        full_update_day = 6;
        full_update_hour = 4;
        http_timeout = 60;
        use_ffprobe_cache = true;
      };

      sonarr = {
        ip = "127.0.0.1";
        port = ports.sonarr;
        base_url = "";
        ssl = false;
        apikey._secret = config.sops.secrets."sonarr-api-key".path;
        only_monitored = true;
        sync_only_monitored_episodes = true;
        sync_only_monitored_series = true;
        series_sync = 60;
        series_sync_on_live = true;
        full_update = "Daily";
        full_update_day = 6;
        full_update_hour = 4;
        http_timeout = 60;
        use_ffprobe_cache = true;
      };
    };
  };

  systemd.services.bazarr.unitConfig.RequiresMountsFor = [
    "/media/Movie"
    "/media/Show"
  ];
}
