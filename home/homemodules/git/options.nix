{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable git";

  userName = lib.mkOption {
    type = lib.types.str;
    description = "The user's name";
    example = ''
      "John Doe"
    '';
  };

  userEmail = lib.mkOption {
    type = lib.types.str;
    description = "The user's email address";
    example = ''
      "john@doe.com"
    '';
  };

  signCommits = lib.mkEnableOption "Enable commit signing";

  signingKey = lib.mkOption {
    type = lib.types.str;
    default = "~/.ssh/id_ed25519.pub";
    description = "Path to the SSH public key used for signing commits.";
  };

  urlRewrites = lib.mkOption {
    type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
    default = {
      "ssh://git@gitea.local.chriphost.gay:${toString mylib.ports.servenix.giteaSsh}/christoph/" = {
        insteadOf = "gitea:";
      };
      "git@github.com:" = {
        insteadOf = "github:";
      };
    };
    description = "Git URL rewrite rules (programs.git.settings.url).";
  };
}
