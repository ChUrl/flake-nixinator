{...}: {
  plugins = {
    treesitter = {
      enable = true;
      nixGrammars = true;
      highlight.enable = true;
      indent.enable = true;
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
