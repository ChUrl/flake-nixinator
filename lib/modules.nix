{
  lib,
  ...
}: {
  # Convenience wrapper for "mkOption" with boolean type.
  mkBoolOption = def: desc:
    lib.mkOption {
      type = lib.types.bool;
      default = def;
      description = desc;
    };

  # Returns "true" if "base" contains "element".
  contains = base: element:
    lib.elem element base;
}
