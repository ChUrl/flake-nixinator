{
  config,
  lib,
  mylib,
  ...
}: let
  cfg = config.systemmodules.authelia;

  # Name of the single instance defined below. The nixpkgs module derives
  # the systemd service and the system user from it (authelia-main).
  instance = config.services.authelia.instances.main;

  usersDatabase = config.sops.templates."authelia-users-database.yml".path;

  renderUser = name: user: ''
    ${name}:
      displayname: "${user.displayName}"
      password: "${config.sops.placeholder.${user.passwordSecret}}"
      email: "${user.email}"
      groups:
  ${lib.concatMapStringsSep "\n" (g: "        - ${g}") user.groups}
  '';
in {
  options.systemmodules.authelia = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf cfg.enable {
    # Backed up by systemmodules/restic
    systemmodules.restic.servicePaths = ["/var/lib/authelia-main"];

    # Served by systemmodules/caddy
    systemmodules.caddy.vhosts.auth = {inherit (cfg) port;};

    sops.secrets =
      {
        "authelia-jwt-secret" = {
          owner = instance.user;
          group = instance.group;
          mode = "0400";
        };

        "authelia-storage-encryption-key" = {
          owner = instance.user;
          group = instance.group;
          mode = "0400";
        };
      }
      // lib.mapAttrs' (_: user: lib.nameValuePair user.passwordSecret {}) cfg.users;

    # The hash stays out of the nix store by using the placeholder
    sops.templates."authelia-users-database.yml" = {
      owner = instance.user;
      group = instance.group;
      mode = "0400";
      content = ''
        users:
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList renderUser cfg.users)}
      '';
    };

    services.authelia.instances.main = {
      enable = true;

      secrets = {
        jwtSecretFile = config.sops.secrets."authelia-jwt-secret".path;
        storageEncryptionKeyFile = config.sops.secrets."authelia-storage-encryption-key".path;
      };

      settings = {
        theme = "dark";

        # Only reachable through the tunnel / the reverse proxy in front of it.
        server.address = "tcp://127.0.0.1:${toString cfg.port}";

        log = {
          level = "info";
          format = "text";
        };

        totp = {
          issuer = cfg.domain;
          period = 30;
          skew = 1;
        };

        authentication_backend.file.path = usersDatabase;

        storage.local.path = "/var/lib/authelia-main/db.sqlite3";
        notifier.filesystem.filename = "/var/lib/authelia-main/notification.txt";

        session = {
          name = "authelia_session";
          expiration = "1h";
          inactivity = "5m";
          remember_me = "1M";
          cookies = [
            {
              domain = cfg.domain;
              authelia_url = cfg.authUrl;
            }
          ];
        };

        regulation = {
          max_retries = 5;
          find_time = "2m";
          ban_time = "5m";
        };

        access_control = {
          # Anything not matched below is denied.
          default_policy = "deny";

          rules = [
            {
              domain = cfg.bypassDomains;
              policy = "bypass";
            }
            {
              domain = cfg.adminDomains;
              policy = "one_factor";
            }
          ];
        };
      };
    };
  };
}
