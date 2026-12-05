{...}: {
  extraFiles."luasnippets/tex.lua".source = ./snippets_latex.lua;

  plugins = {
    luasnip = {
      enable = true;
      settings.enable_autosnippets = false;
      fromLua = [{}];
    };

    colorful-menu.enable = true;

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
            draw = {
              columns = [
                ["kind_icon"]
                {
                  __unkeyed-1 = "label";
                  gap = 1;
                }
              ];
              components.label = {
                text.__raw = ''
                  function(ctx)
                    return require("colorful-menu").blink_components_text(ctx)
                  end
                '';
                highlight.__raw = ''
                  function(ctx)
                    return require("colorful-menu").blink_components_highlight(ctx)
                  end
                '';
              };
            };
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

        sources = {
          default = ["lsp" "path" "snippets" "omni"];
          # VimTeX's omnifunc runs synchronously on the main thread and stalls on
          # the first `\`; texlab handles LaTeX completion asynchronously.
          per_filetype = {
            tex = ["lsp" "path" "snippets"];
            plaintex = ["lsp" "path" "snippets"];
          };
          # Drop any LSP completion items containing NUL bytes so Neovim's
          # Lua->Vim bridge never marshals them as Blobs into strdisplaywidth (E976).
          providers.lsp.transform_items.__raw = ''
            function(_, items)
              return vim.tbl_filter(function(item)
                if type(item.label) == "string" and item.label:find("%z") then
                  return false
                end
                if type(item.detail) == "string" and item.detail:find("%z") then
                  return false
                end
                return true
              end, items)
            end
          '';
        };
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

    ts-comments = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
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
