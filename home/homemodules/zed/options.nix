{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable zed editor";

  fontSize = lib.mkOption {
    type = lib.types.int;
    default = 14;
    description = "Buffer font size.";
  };

  uiFontSize = lib.mkOption {
    type = lib.types.int;
    default = 16;
    description = "UI font size.";
  };

  extraExtensions = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = "Additional Zed extensions to install.";
  };

  extraSettings = lib.mkOption {
    type = lib.types.attrs;
    default = {};
    description = "Extra Zed userSettings recursively merged over the defaults.";
  };
}
