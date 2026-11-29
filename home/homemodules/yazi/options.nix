{
  lib,
  mylib,
  ...
}: {
  enable = lib.mkEnableOption "Enable the yazi terminal file manager";

  extraKeymaps = lib.mkOption {
    type = lib.types.listOf lib.types.attrs;
    default = [];
    description = "Additional mgr.prepend_keymap entries appended to Yazi's keybindings.";
  };
}
