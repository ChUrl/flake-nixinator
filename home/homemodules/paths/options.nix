{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  nixflake = lib.mkOption {
    type = lib.types.path;
    apply = toString;
    example = lib.literalExpression ''"''${config.home.homeDirectory}/NixFlake"'';
    description = "Location of the NixFlake working copy";
  };

  dotfiles = lib.mkOption {
    type = lib.types.path;
    apply = toString;
    example = lib.literalExpression ''"''${config.paths.nixflake}/config"'';
    description = "Location of the NixFlake working copy's config directory";
  };
}
