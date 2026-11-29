{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable common packages";

  minimal = lib.mkEnableOption "Install only the slim core CLI package set (for minimal hosts like VPS)";

  extraPackages = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [];
    description = "Additional user packages to install.";
  };
}
