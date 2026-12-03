{
  config,
  lib,
  mylib,
  ...
}: let
  cfg = config.systemmodules.nix-cache;
  clients = lib.concatStringsSep ", " cfg.allowedClients;
in {
  options.systemmodules.nix-cache = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf cfg.enable {
    sops.secrets."nix-cache-private-key" = {};

    services.harmonia.cache = {
      enable = true;
      signKeyPaths = [config.sops.secrets."nix-cache-private-key".path];
      settings = {
        bind = "[::]:${toString cfg.port}";
        # Prefer this cache over cache.nixos.org (priority 40), matching nix-serve's old default.
        priority = 30;
      };
    };

    # The cache is read-only, but only the servers need it.
    networking.firewall.extraInputRules = ''
      ip saddr { ${clients} } tcp dport ${toString cfg.port} accept
    '';
  };
}
