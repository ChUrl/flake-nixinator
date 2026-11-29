{
  lib,
  mylib,
  ...
}: {
  enable = mylib.modules.mkBoolOption true ''
    Install and decrypt sops secrets using the host's age key.
  '';

  sopsFile = lib.mkOption {
    type = lib.types.path;
    default = ./secrets.yaml;
    description = ''
      Default encrypted sops file for this host. Hosts with their own private
      secrets file (e.g. wslix, wslren) override this to `./secrets.yaml`.
    '';
  };

  useSharedSecrets = mylib.modules.mkBoolOption true ''
    Whether this host's `sopsFile` contains the shared homelab secrets
    (`nix-github-token`, `ssh-private-key`, etc.). Disable on hosts that use a
    separate per-host secrets file.
  '';

  secrets = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    description = ''
      Secrets installed and owned by the interactive user.
    '';
    example = lib.literalExpression ''["docker-password"]'';
    default = [];
  };

  bootSecrets = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    description = ''
      Secrets that have to be available before users are created
      (`neededForUsers`). They cannot be owned by a user.
    '';
    example = lib.literalExpression ''["user-password"]'';
    default = [];
  };
}
