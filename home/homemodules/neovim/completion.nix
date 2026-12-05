{...}: {
  extraFiles."luasnippets/tex.lua".source = ./snippets_latex.lua;

  plugins = {
    luasnip = {
      enable = true;
      settings.enable_autosnippets = false;
      fromLua = [{}];
    };

    blink-cmp = {
      enable = true;
      # Capabilities are configured directly on lsp.servers."*"
      setupLspCapabilities = false;
      settings = {
        keymap.preset = "enter";

        completion = {
          keyword.range = "full";
          accept.auto_brackets.enabled = true;
          menu = {
            enabled = true;
            auto_show = true;
            scrollbar = true;
            border = "rounded";
          };
          documentation = {
            auto_show = true;
            auto_show_delay_ms = 250;
            treesitter_highlighting = true;
            window = {
              scrollbar = true;
              border = "rounded";
            };
          };
          ghost_text.enabled = false;
        };

        signature = {
          enabled = true;
          window.border = "rounded";
        };

        snippets.preset = "luasnip";

        fuzzy = {
          frecency.enabled = true;
          use_proximity = true;
        };

        sources.default = ["lsp" "path" "snippets" "omni"];
        cmdline.enabled = false;
        term.enabled = false;

        appearance = {
          use_nvim_cmp_as_default = true;
          nerd_font_variant = "mono";
        };
      };
    };

    blink-pairs = {
      enable = true;
      settings = {
        mappings.enabled = true;
        highlights = {
          enabled = true;
          matchparen.enabled = true;
        };
      };
    };

    ts-autotag.enable = true;

    ts-context-commentstring.enable = true;

    comment = {
      enable = true;
      settings = {
        pre_hook = "require('ts_context_commentstring.integrations.comment_nvim').create_pre_hook()";
        mappings = {
          basic = true;
          extra = false;
        };
        opleader = {
          line = "<C-c>";
          block = "<C-b>";
        };
        toggler = {
          line = "<C-c>";
          block = "<C-b>";
        };
      };
    };

    neogen = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["Neogen"];
      };
      settings.snippet_engine = "luasnip";
    };

    # NixVim's intellitab module binds `<Tab>` via `require('intellitab').indent`
    # at startup, so it must stay eagerly loaded (pack/start).
    intellitab.enable = true;
  };
}
