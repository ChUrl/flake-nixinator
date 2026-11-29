{
  lib,
  mylib,
  pkgs,
  ...
}: {
  enable = lib.mkEnableOption "Enable jellyfin-tui";

  serverName = lib.mkOption {
    type = lib.types.str;
    default = "Mafia Dortmund";
    description = "Display name of the Jellyfin server.";
  };

  serverUrl = lib.mkOption {
    type = lib.types.str;
    default =
      if pkgs.stdenv.hostPlatform.isLinux
      then "https://jellyfin.local.chriphost.gay"
      else "https://jellyfin.vps.chriphost.gay";
    description = "Base URL of the Jellyfin server.";
  };

  username = lib.mkOption {
    type = lib.types.str;
    default = "root";
    description = "Jellyfin login username.";
  };

  discordAppId = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = "1466134677537685546";
    description = "Discord Rich Presence application ID (null to disable).";
  };
}
