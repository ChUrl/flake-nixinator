{
  lib,
  mylib,
  headless ? false,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "NeoVim";
  alias = mkBoolOption false "Link nvim to vim/vi";
  neovide = mkEnableOption "NeoVide";
  full = mkBoolOption (!headless) "Enable full IDE toolchains, LSPs, linters, formatters, and desktop plugins";

  vimtexPdfViewer = mkOption {
    type = types.enum ["zathura" "sioyek"];
    default = "zathura";
    description = "PDF viewer used by VimTeX.";
  };

  fontSize = mkOption {
    type = types.int;
    default = 12;
    description = "Font size used by Neovide guifont.";
  };

  neovideRefreshRate = mkOption {
    type = types.int;
    default = 165;
    description = "Target refresh rate for Neovide.";
  };

  extraTerminals = mkOption {
    type = types.attrsOf (types.submodule {
      options = {
        cmd = mkOption {
          type = types.str;
          description = "Shell command executed inside the floating Snacks terminal.";
        };
        key = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "Optional normal-mode keymap to toggle this terminal.";
        };
        desc = mkOption {
          type = types.str;
          default = "Toggle Terminal";
          description = "Keymap description.";
        };
      };
    });
    default = {};
    description = "Extra host-specific floating Snacks terminal shortcuts.";
  };
}
