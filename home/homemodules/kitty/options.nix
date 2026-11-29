{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Kitty";

  fontSize = mkOption {
    type = types.int;
    default = 12;
    description = "Terminal font size.";
  };
}
