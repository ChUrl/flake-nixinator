{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable the btop system monitor";

  cuda = lib.mkEnableOption "Enable Cuda support for btop";

  shownBoxes = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "cpu gpu0 mem net proc";
    description = "Boxes shown by btop (defaults to including gpu0 only when cuda is enabled).";
  };
}
