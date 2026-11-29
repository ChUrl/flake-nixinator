{mylib, ...}: let
  webPort = mylib.ports.servenix.mailpitWeb;
  smtpPort = mylib.ports.servenix.mailpitSmtp;
in {
  # Backed up by systemmodules/restic (DynamicUser state lives in /var/lib/private)
  systemmodules.restic.servicePaths = ["/var/lib/private/mailpit"];

  # Served by systemmodules/caddy
  systemmodules.caddy.vhosts.mailpit = {port = webPort;};

  # SMTP is published for the containers that send mail (ente), but the firewall
  # only allows it on the docker bridges, never on the LAN.
  networking.firewall.extraInputRules = ''
    iifname "br-*" tcp dport ${toString smtpPort} accept
  '';

  services.mailpit.instances.default = {
    database = "mailpit.db";
    max = 5000;

    # Web UI: only reachable from the host's Caddy
    listen = "127.0.0.1:${toString webPort}";

    # SMTP: reachable from containers via 192.168.86.25:${toString smtpPort}
    smtp = "0.0.0.0:${toString smtpPort}";
  };
}
