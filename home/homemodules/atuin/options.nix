{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Atuin shell history";

  sync = {
    enable = mkBoolOption true "Enable syncing history with the self-hosted Atuin server.";

    address = mkOption {
      type = types.str;
      default = "https://atuin.local.chriphost.gay";
      description = "Base URL of the self-hosted Atuin sync server.";
    };
  };
}
