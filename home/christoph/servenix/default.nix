{
  pkgs,
  nixosConfig,
  config,
  lib,
  mylib,
  username,
  ...
}: {
  config = {
    homemodules = {
      # Hit the local Atuin instance directly instead of hairpinning through thinknix
      atuin.sync.address = "http://127.0.0.1:${toString mylib.ports.servenix.atuin}";
      btop.cuda = true;
    };

    home.packages = with pkgs; [
      docker-compose
    ];

    home.stateVersion = "26.11";
  };
}
