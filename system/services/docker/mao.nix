{
  config,
  lib,
  pkgs,
  ...
}: let
  maoVersion = "latest";
in {
  sops.secrets."mao-discord-token" = {};

  # If we need to pass secrets to containers we can't use plain env variables.
  sops.templates."mao_secrets.env".content = ''
    DISCORD_TOKEN=${config.sops.placeholder.mao-discord-token}
  '';

  virtualisation.oci-containers.containers = {
    mao = {
      image = "gitea.vps.chriphost.gay/christoph/discord-mao:${maoVersion}";
      autoStart = true;

      dependsOn = [];

      ports = [];

      volumes = [];

      environment = {
        DOCKER = "True";
        QUOTES_CHANNEL_ID = "1583108586584932362";
      };

      environmentFiles = [
        config.sops.templates."mao_secrets.env".path
      ];

      extraOptions = [
        "--init" # Make an init process take up PID 1, to make python receive the SIGTERM
        "--net=behind-nginx"
      ];
    };
  };
}
