{
  lib,
  neovim,
  ...
}: {
  plugins = {
    treesitter = {
      enable = true;
      nixGrammars = true;
      highlight = {
        enable = true;
        # Let VimTeX handle LaTeX syntax (conceal, \todo, package syntax, math text objects)
        # while keeping the latex grammar installed for markdown math injections.
        disable = lib.optionals neovim.full ["latex"];
      };
      indent = {
        enable = true;
        disable = lib.optionals neovim.full ["latex"];
      };
      luaConfig.post = ''
        -- Tell treesitter that GLSL shader filetypes use the glsl parser
        vim.treesitter.language.register("glsl", "vert")
        vim.treesitter.language.register("glsl", "frag")
      '';
    };

    origami = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPre" "BufNewFile"];
      };
      settings = {};
    };
  };
}
