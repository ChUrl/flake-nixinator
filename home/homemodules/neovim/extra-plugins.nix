# Plugins without a native NixVim module, lazy-loaded via lz.n
{
  pkgs,
  color,
  ...
}: {
  extraPlugins = with pkgs.vimPlugins; [
    quickfix-reflector-vim
    {
      plugin = tabby-nvim;
      optional = true;
    }
    {
      plugin = nvim-window-picker;
      optional = true;
    }
    {
      plugin = winshift-nvim;
      optional = true;
    }
  ];

  plugins.lz-n = {
    enable = true;
    plugins = [
      {
        __unkeyed-1 = pkgs.vimPlugins.tabby-nvim.pname;
        event = ["BufReadPost" "BufNewFile"];
        after = ''
          function()
            require("tabby").setup({
              line = function(line)
                local crust = { fg = "#${color.hex.crust}", bg = "#${color.hex.crust}" }
                local mantle = { fg = "#${color.hex.mantle}", bg = "#${color.hex.mantle}" }
                local text = { fg = "#${color.hex.text}", bg = "#${color.hex.crust}" }
                local accent = { fg = "#${color.hex.accent}", bg = "#${color.hex.accent}" }

                local numtabs = vim.call("tabpagenr", "$")

                return {
                  {
                    { " NEOVIM ", hl = { fg = "#${color.hex.base}", bg = "#${color.hex.accent}", style = "bold" } },
                  },
                  line.tabs().foreach(function(tab)
                    local hl = tab.is_current() and { fg = "#${color.hex.accent}", bg = "#${color.hex.crust}", style = "bold" } or text
                    local sep_start = tab.number() == 1 and "" or ""
                    local sep_end = tab.number() == numtabs and "" or ""

                    return {
                      line.sep(sep_start, accent, crust),
                      tab.number(),
                      tab.name(),
                      line.sep(sep_end, crust, mantle),
                      hl = hl,
                      margin = " ",
                    }
                  end),
                  hl = mantle,
                }
              end,
            })
          end
        '';
      }
      {
        __unkeyed-1 = pkgs.vimPlugins.nvim-window-picker.pname;
        event = ["DeferredUIEnter"];
        after = ''
          function()
            require("window-picker").setup({
              hint = "floating-big-letter",
              show_prompt = false,
              filter_rules = {
                autoselect_one = false,
                include_current_win = false,
                bo = {
                  filetype = { "NvimTree", "snacks_picker_list", "snacks_picker_input", "notify", "TelescopePrompt", "noice" },
                  buftype = { "terminal", "quickfix" },
                },
              },
            })
          end
        '';
      }
      {
        __unkeyed-1 = pkgs.vimPlugins.winshift-nvim.pname;
        cmd = ["WinShift"];
        after = ''
          function()
            require("winshift").setup({
              highlight_moving_win = true,
              keymaps = {
                disable_defaults = true,
                win_move_mode = {
                  h = "left",
                  j = "down",
                  k = "up",
                  l = "right",
                },
              },
            })
          end
        '';
      }
    ];
  };
}
