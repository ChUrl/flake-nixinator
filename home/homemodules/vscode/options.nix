{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Visual Studio Code";

  fontSize = mkOption {
    type = types.int;
    default = 14;
    description = "Editor font size.";
  };

  extraExtensions = mkOption {
    type = types.listOf types.package;
    default = [];
    description = "Additional VS Code extensions to install.";
  };

  extraUserSettings = mkOption {
    type = types.attrs;
    default = {};
    description = "Extra VS Code userSettings merged over the defaults.";
  };
}
