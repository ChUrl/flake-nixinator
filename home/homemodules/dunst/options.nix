{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable dunst";
}
