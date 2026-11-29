{
  mylib,
  config,
  ...
}: let
  solidtimeVersion = "0.22.1";
  gotenbergVersion = "8";
  ports = mylib.ports.servenix;

  # Shared by app, queue and scheduler
  solidtimeEnv = {
    APP_NAME = "solidtime";
    APP_ENV = "production";
    APP_DEBUG = "false";

    # Caddy terminates TLS and forwards plain HTTP; without APP_FORCE_HTTPS the
    # app would build http:// links and send session cookies insecurely.
    APP_URL = "https://time.local.chriphost.gay";
    APP_FORCE_HTTPS = "true";

    # The public name is a Caddy alias here and is forwarded by the VPS with the
    # Host header preserved (see systemmodules.caddy.vhosts.time and the VPS
    # forwarding list in system/thinknix). solidtime's TrustHosts middleware
    # only accepts the APP_URL host plus the entries listed here, otherwise a
    # request over the public name fails with "This hostname is not configured
    # for this instance".
    TRUSTED_HOSTS = "time.vps.chriphost.gay";

    # No self-service signup (`on`/`invite-only`/`off`). The first user is
    # created with `docker exec solidtime php artisan admin:user:create ...`.
    APP_ENABLE_REGISTRATION = "off";

    # Caddy runs on the host, so it shows up as the docker bridge gateway
    # (172.16.0.0/12 covers all bridges), not as 127.0.0.1.
    TRUSTED_PROXIES = "172.16.0.0/12";

    # Shared PostgreSQL instance (see services.postgresql below)
    DB_CONNECTION = "pgsql";
    DB_HOST = "host.docker.internal";
    DB_PORT = toString ports.postgresql;
    DB_DATABASE = "solidtime";
    DB_USERNAME = "solidtime";
    DB_SSL_MODE = "prefer";

    # Reminders etc. are handled by the worker container
    QUEUE_CONNECTION = "database";

    # NOTE: Must be `file`, not `database`: the `cache`/`cache_locks` tables are
    #       created by the migrations, but `migrate --isolated` and
    #       `optimize:clear` take a cache lock before any migration runs, so a
    #       database cache store makes the first boot fail (relation "cache"
    #       does not exist). Backed by the shared storage volume, so locks and
    #       caches are still shared between app, queue and scheduler.
    CACHE_DRIVER = "file";

    FILESYSTEM_DISK = "local";
    PUBLIC_FILESYSTEM_DISK = "public";

    GOTENBERG_URL = "http://gotenberg:3000";

    # No SMTP on servenix; outgoing mails land in the container log
    MAIL_MAILER = "log";

    LOG_CHANNEL = "stderr";
    LOG_LEVEL = "info";

    TZ = "Europe/Berlin";
  };

  solidtimeCommon = {
    image = "solidtime/solidtime:${solidtimeVersion}";
    autoStart = true;

    login = mylib.containers.mkDockerLogin config;

    volumes = [
      # Sessions/files/compiled views, shared by all three containers.
      # Backed up with /var/lib/docker/volumes by systemmodules/docker.
      "solidtime_storage:/var/www/html/storage"
    ];

    environmentFiles = [
      config.sops.templates."solidtime.env".path
    ];

    extraOptions = [
      "--net=behind-nginx"
      "--add-host=host.docker.internal:host-gateway"
    ];
  };
in {
  # Served by systemmodules/caddy. The public name is forwarded by the VPS
  # (wildcard) to thinknix, which proxies to servenix's Caddy with the Host
  # header preserved, so the alias is served here as plain HTTP.
  systemmodules.caddy.vhosts.time = {
    port = ports.solidtime;
    aliases = ["time.vps.chriphost.gay"];
  };

  sops.secrets = {
    "solidtime-app-key" = {};
    "solidtime-passport-private-key" = {};
    "solidtime-passport-public-key" = {};
    "solidtime-db-password" = {};
  };

  # PASSPORT_* are single-line PEMs with literal `\n` escapes — exactly the
  # format `docker run --rm solidtime/solidtime:<tag> php artisan
  # self-host:generate-keys` prints — dotenv expands them back to newlines.
  sops.templates."solidtime.env" = {
    mode = "0400";

    content = ''
      APP_KEY=${config.sops.placeholder."solidtime-app-key"}
      PASSPORT_PRIVATE_KEY="${config.sops.placeholder."solidtime-passport-private-key"}"
      PASSPORT_PUBLIC_KEY="${config.sops.placeholder."solidtime-passport-public-key"}"
      DB_PASSWORD=${config.sops.placeholder."solidtime-db-password"}
      SUPER_ADMINS=christoph.urlacher@protonmail.com
    '';
  };

  # Reuses the shared PostgreSQL instance (same pattern as ente-db.nix and
  # scanopy.nix): containers cannot use the unix socket, so the role gets a
  # SCRAM verifier and the DB is reached over TCP through the docker bridge.
  services.postgresql = {
    enableTCPIP = true;

    ensureDatabases = ["solidtime"];

    ensureUsers = [
      {
        name = "solidtime";
        ensureDBOwnership = true;
        ensureClauses = {
          login = true;
          # SCRAM-SHA-256 verifier for sops `solidtime-db-password`
          password = "SCRAM-SHA-256$4096:aotiJnPs70NhDX2Zy29m2Q==$SPeZyUewbZP++1oIEaKulaEQll6jb8BAAuHjprI+Gpo=:bb9UlmJQI9o2eFjzzz3sCe7b48dJEIKVi7fTcYcpVAA=";
        };
      }
    ];

    authentication = ''
      host all solidtime 172.16.0.0/12 scram-sha-256
    '';
  };

  # Containers cannot authenticate over the unix socket, so they need TCP.
  # ente-db.nix already contributes this rule; repeated here so this service
  # does not silently depend on ente being enabled.
  networking.firewall.extraInputRules = ''
    iifname "br-*" tcp dport ${toString ports.postgresql} accept
  '';

  systemd.services.docker-solidtime.after = ["postgresql.service"];

  virtualisation.oci-containers.containers = {
    solidtime = {
      inherit (solidtimeCommon) image autoStart login volumes environmentFiles extraOptions;

      ports = [
        # Caddy is the only client
        "127.0.0.1:${toString ports.solidtime}:8000"
      ];

      environment =
        solidtimeEnv
        // {
          CONTAINER_MODE = "http";

          # Runs `php artisan migrate --isolated --force` on start. Only the app
          # container gets this; their three migrations would race otherwise.
          AUTO_DB_MIGRATE = "true";
        };
    };

    solidtime-queue = {
      inherit (solidtimeCommon) image autoStart login volumes environmentFiles extraOptions;

      dependsOn = ["solidtime"];

      environment =
        solidtimeEnv
        // {
          CONTAINER_MODE = "worker";
          WORKER_COMMAND = "php /var/www/html/artisan queue:work";
        };
    };

    solidtime-scheduler = {
      inherit (solidtimeCommon) image autoStart login volumes environmentFiles extraOptions;

      dependsOn = ["solidtime"];

      environment =
        solidtimeEnv
        // {
          CONTAINER_MODE = "scheduler";
        };
    };

    gotenberg = {
      image = "gotenberg/gotenberg:${gotenbergVersion}";
      autoStart = true;

      login = mylib.containers.mkDockerLogin config;

      extraOptions = [
        "--net=behind-nginx"
      ];
    };
  };
}
