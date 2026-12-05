{mylib, ...}: let
  port = mylib.ports.servenix.atuin;
in {
  # Served by systemmodules/caddy (LAN-only: https://atuin.local.chriphost.gay).
  # The PostgreSQL database is backed up automatically by servenix's pg_dumpall
  # restic prepareCommand.
  systemmodules.caddy.vhosts.atuin = {inherit port;};

  services.atuin = {
    enable = true;
    host = "127.0.0.1";
    inherit port;
    database.createLocally = true;

    # LAN-only service (not exposed via VPS), so keeping registration open is fine.
    openRegistration = true;
  };
}
