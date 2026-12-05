{...}: {
  plugins = {
    gitsigns = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings = {
          event = ["BufReadPost" "BufNewFile"];
          cmd = ["Gitsigns"];
        };
      };
      settings = {
        numhl = false;
        linehl = false;
        current_line_blame = true;
        current_line_blame_opts.delay = 50;
      };
      luaConfig.post = ''
        -- gitsigns.setup() sets GitSignsChangeLn -> DiffChange (blue) with default=true
        -- if the group is empty, and a non-empty line_hl_group background swallows
        -- word_diff inline highlights on modified lines. Clear it after setup so
        -- linehl only highlights entirely added lines while word_diff pops on edits.
        local function clear_change_ln()
          vim.api.nvim_set_hl(0, "GitSignsChangeLn", {})
        end
        clear_change_ln()
        vim.api.nvim_create_autocmd("ColorScheme", {
          group = vim.api.nvim_create_augroup("gitsigns_clear_change_ln", { clear = true }),
          callback = clear_change_ln,
        })
      '';
    };

    codediff = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["CodeDiff"];
      };
    };

    unified = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["Unified"];
      };
    };
  };
}
