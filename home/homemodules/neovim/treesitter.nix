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

    rainbow-delimiters.enable = true;

    nvim-ufo = {
      enable = true;
      # Folding capabilities are configured directly on lsp.servers."*"
      setupLspCapabilities = false;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
    };

    illuminate = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        filetypes_denylist = [
          "DressingSelect"
          "Outline"
          "alpha"
          "harpoon"
          "toggleterm"
          "neo-tree"
          "Spectre"
          "reason"
        ];
      };
    };
  };
}
