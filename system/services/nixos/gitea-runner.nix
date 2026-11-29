{
  config,
  hostname,
  mylib,
  ...
}: {
  sops.secrets."gitea-runner-token" = {};

  services.gitea-actions-runner.instances.${hostname} = {
    enable = true;
    name = hostname;

    # gitea runs on this host; jobs still clone through the public URL because
    # that is what the instance hands out (ROOT_URL).
    url = "http://127.0.0.1:${toString mylib.ports.servenix.gitea}";
    tokenFile = config.sops.secrets."gitea-runner-token".path;

    # Same labels as the container that is being replaced
    labels = [
      # "ubuntu-22.04:docker://ghcr.io/catthehacker/ubuntu:custom-22.04"
      "ubuntu-24.04:docker://ghcr.io/catthehacker/ubuntu:custom-24.04"
      # "ubuntu-26.04:docker://ghcr.io/catthehacker/ubuntu:custom-26.04-dev"
    ];

    settings = {
      runner = {
        capacity = 1;
        timeout = "3h";
      };

      # Run CI job containers on Docker's default `bridge` (docker0) so they
      # do not inherit `iifname "br-*"` host-service rules (Postgres/Mailpit/Scanopy).
      container.network = "bridge";
    };
  };
}
