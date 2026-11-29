{
  lib,
  mylib,
  ...
}: let
  inherit (lib) mkEnableOption mkOption types;
in {
  enable = mkEnableOption "Authelia authentication portal";

  port = mkOption {
    type = types.port;
    default = mylib.ports.thinknix.authelia;
    description = "Loopback port Authelia listens on.";
  };

  domain = mkOption {
    type = types.str;
    default = "chriphost.gay";
    description = "Base domain the session cookie is valid for.";
  };

  authUrl = mkOption {
    type = types.str;
    default = "https://auth.local.chriphost.gay";
    description = "URL the portal is reachable at.";
  };

  bypassDomains = mkOption {
    type = types.listOf types.str;
    default = [
      "auth.chriphost.gay"
      "auth.local.chriphost.gay"
      "auth.vps.chriphost.gay"
    ];
    description = "Domains that bypass Authelia authentication (the portal itself).";
  };

  adminDomains = mkOption {
    type = types.listOf types.str;
    default = ["*.local.chriphost.gay"];
    description = ''
      Domains behind Authelia (password only).

      Nextcloud, Immich, Paperless, ntfy, Gitea don't use Authelia deliberately
      so their mobile apps continue to work.
    '';
  };

  users = mkOption {
    type = types.attrsOf (types.submodule {
      options = {
        displayName = mkOption {
          type = types.str;
          description = "Display name for the user.";
        };
        email = mkOption {
          type = types.str;
          description = "Email address for the user.";
        };
        passwordSecret = mkOption {
          type = types.str;
          description = "sops secret name containing the Argon2/bcrypt password hash.";
        };
        groups = mkOption {
          type = types.listOf types.str;
          default = ["admins"];
          description = "Authelia groups for the user.";
        };
      };
    });
    default = {
      christoph = {
        displayName = "Christoph";
        email = "christoph.urlacher@protonmail.com";
        passwordSecret = "authelia-password-hash";
        groups = ["admins"];
      };
    };
    description = "File-backed Authelia users rendered via sops templates.";
  };
}
