{mylib, ...}: let
  port = mylib.ports.servenix.seerr;
in {
  # Seerr uses DynamicUser=true, so StateDirectory lives under /var/lib/private/seerr
  # (/var/lib/seerr is a symlink, which restic does not follow).
  systemmodules.restic.servicePaths = ["/var/lib/private/seerr"];

  # Served by systemmodules/caddy (LAN-only: https://seerr.local.chriphost.gay)
  systemmodules.caddy.vhosts.seerr = {inherit port;};

  services.seerr = {
    enable = true;
    inherit port;
  };

  # Bind to loopback only; Caddy is the only client.
  systemd.services.seerr.environment.HOST = "127.0.0.1";
}
