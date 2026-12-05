{
  lib,
  color,
  neovim,
  ...
}: let
  bubblesTheme = ''
    {
      normal = {
        a = { fg = "#${color.hex.base}", bg = "#${color.hex.accent}", gui = "bold" },
        b = { fg = "#${color.hex.text}", bg = "#${color.hex.crust}" },
        c = { fg = "#${color.hex.text}", bg = "NONE" },
      },
      insert = {
        a = { fg = "#${color.hex.base}", bg = "#${color.hex.green}", gui = "bold" },
        b = { fg = "#${color.hex.green}", bg = "#${color.hex.crust}" },
      },
      visual = {
        a = { fg = "#${color.hex.base}", bg = "#${color.hex.blue}", gui = "bold" },
        b = { fg = "#${color.hex.blue}", bg = "#${color.hex.crust}" },
      },
      replace = {
        a = { fg = "#${color.hex.base}", bg = "#${color.hex.red}", gui = "bold" },
        b = { fg = "#${color.hex.red}", bg = "#${color.hex.crust}" },
      },
      command = {
        a = { fg = "#${color.hex.base}", bg = "#${color.hex.peach}", gui = "bold" },
        b = { fg = "#${color.hex.peach}", bg = "#${color.hex.crust}" },
      },
      inactive = {
        a = { fg = "#${color.hex.text}", bg = "#${color.hex.base}" },
        b = { fg = "#${color.hex.text}", bg = "#${color.hex.base}" },
        c = { fg = "#${color.hex.text}", bg = "NONE" },
      },
    }
  '';

  defaultPickerLayout = ''
    function()
      return vim.o.columns >= 120 and "default" or "vertical"
    end
  '';
in {
  colorschemes.catppuccin = {
    enable = true;
    settings = {
      flavour = color.flavor;
      background = {
        light = "latte";
        dark = "mocha";
      };
      term_colors = true;
      default_integrations = true;
      integrations = {
        blink_cmp = true;
        blink_pairs = true;
        dashboard = true;
        dropbar = {
          enabled = true;
          color_mode = true;
        };
        flash = true;
        mini.enabled = true;
        noice = true;
        native_lsp = {
          enabled = true;
          virtual_text = {
            errors = ["italic"];
            hints = ["italic"];
            warnings = ["italic"];
            information = ["italic"];
            ok = ["italic"];
          };
          underlines = {
            errors = ["underline"];
            hints = ["underline"];
            warnings = ["underline"];
            information = ["underline"];
            ok = ["underline"];
          };
          inlay_hints.background = true;
        };
        notify = true;
        treesitter = true;
        telescope.enabled = true;
        lsp_trouble = true;
        which_key = true;
      };
      custom_highlights = ''
        function(colors)
          local U = require("catppuccin.utils.colors")
          local add_bg = U.darken(colors.green, 0.28, colors.base)
          local change_bg = U.darken("#e5c850", 0.32, colors.base)
          local delete_bg = U.darken(colors.red, 0.28, colors.base)
          local delete_context_bg = U.darken(colors.red, 0.16, colors.base)
          local delete_change_bg = U.darken(colors.red, 0.36, colors.base)
          return {
            -- Green for added lines, red for virtual reference/deleted lines,
            -- warm yellow for inline modified chunks in the current buffer
            MiniDiffOverAdd = { bg = add_bg },
            MiniDiffOverDelete = { bg = delete_bg },
            MiniDiffOverContext = { bg = delete_context_bg },
            MiniDiffOverChange = { bg = delete_change_bg },
            MiniDiffOverChangeBuf = { bg = change_bg },
          }
        end
      '';
    };
  };

  plugins = {
    mini = {
      enable = true;
      mockDevIcons = true;
      modules = {
        icons = {};
        ai = {
          n_lines = 500;
        };
        diff = {
          view = {
            style = "sign";
            signs = {
              add = "▎";
              change = "▎";
              delete = "";
            };
          };
        };
        move = {};
        surround = {};
      };
    };
    nui.enable = true;

    which-key = {
      enable = true;
      settings = {
        preset = "helix";
        delay = 50;
        triggers = [
          {
            __unkeyed-1 = "<auto>";
            mode = "nxso";
          }
          {
            __unkeyed-1 = "s";
            mode = ["n" "x"];
          }
        ];
      };
    };

    lualine = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        extensions = ["fzf" "quickfix" "trouble"];
        options = {
          theme.__raw = bubblesTheme;
          always_divide_middle = true;
          globalstatus = true;
          ignore_focus = ["snacks_picker_list" "snacks_picker_input"];
          section_separators = {
            left = "";
            right = "";
          };
          component_separators = {
            left = "";
            right = "";
          };
        };
        sections = {
          lualine_a.__raw = ''{ { "mode", separator = {} } }'';
          lualine_b.__raw = ''
            {
              { "branch", on_click = function() vim.cmd("LazyGit") end },
              { "diff", on_click = function() vim.cmd("CodeDiff") end },
              { "diagnostics", on_click = function() vim.cmd("Trouble diagnostics toggle") end },
              { "filename", path = 1 },
            }
          '';
          lualine_c = [];
          lualine_x = [];
          lualine_y = ["filetype" "encoding" "fileformat"];
          lualine_z.__raw = ''{ { "location", separator = {} } }'';
        };
        inactive_sections = {
          lualine_a = [];
          lualine_b = ["filename"];
          lualine_c = [];
          lualine_x = [];
          lualine_y = [];
          lualine_z = ["location"];
        };
      };
      luaConfig.post = ''
        require("lualine").hide({
          place = { "tabline" },
          unhide = false,
        })
      '';
    };

    noice = {
      enable = true;
      settings = {
        presets = {
          bottom_search = false;
          command_palette = true;
          long_message_to_split = true;
          inc_rename = true;
          lsp_doc_border = true;
        };
        lsp = {
          progress.enabled = true;
          hover.enabled = true;
          signature.enabled = false; # Use blink.cmp
          message.enabled = true;
          documentation = {
            view = "hover";
            opts = {
              lang = "markdown";
              replace = true;
              render = "plain";
              border = "rounded";
              format = ["{message}"];
              win_options = {
                concealcursor = "n";
                conceallevel = 3;
              };
            };
          };
          override = {
            "vim.lsp.util.convert_input_to_markdown_lines" = true;
            "vim.lsp.util.stylize_markdown" = true;
            "cmp.entry.get_documentation" = true;
          };
        };
        notify.enabled = true;
        popupmenu = {
          enabled = true;
          backend = "nui";
        };
        routes = [
          # Hide inline search count info
          {
            filter = {
              event = "msg_show";
              kind = "search_count";
            };
            opts.skip = true;
          }
        ];
      };
    };

    snacks = {
      enable = true;
      settings = {
        bigfile = {
          enabled = true;
          notify = true;
          size = 1.5 * 1024 * 1024;
          line_length = 1000;
        };
        bufdelete.enabled = false;
        dashboard = {
          enabled = true;
          preset = {
            keys = [
              {
                icon = " ";
                key = "f";
                desc = "Find File";
                action = "<cmd>lua Snacks.dashboard.pick('files')<cr>";
              }
              {
                icon = " ";
                key = "n";
                desc = "New File";
                action = "<cmd>ene | startinsert<cr>";
              }
              {
                icon = " ";
                key = "g";
                desc = "Find Text";
                action = "<cmd>lua Snacks.dashboard.pick('live_grep')<cr>";
              }
              {
                icon = " ";
                key = "r";
                desc = "Recent Files";
                action = "<cmd>lua Snacks.dashboard.pick('oldfiles')<cr>";
              }
              {
                icon = " ";
                key = "s";
                desc = "Restore Session";
                action = "<cmd>Persisted select<cr>";
              }
              {
                icon = " ";
                key = "q";
                desc = "Quit";
                action = "<cmd>quitall<cr>";
              }
            ];
          };
          # Omit the default `startup` section, which calls require("lazy.stats")
          sections = [
            {section = "header";}
            {
              section = "keys";
              gap = 1;
              padding = 1;
            }
          ];
        };
        debug.enabled = false;
        dim.enabled = false;
        explorer = {
          enabled = true;
          replace_netrw = false; # Use yazi
        };
        gh.enabled = false;
        git.enabled = false;
        gitbrowse.enabled = false;
        image.enabled = false;
        indent.enabled = false;
        input.enabled = true;
        keymap.enabled = false;
        layout.enabled = false;
        lazygit.enabled = true;
        notifier.enabled = true;
        picker = {
          enabled = true;
          layout = {
            cycle = true;
            preset.__raw = defaultPickerLayout;
          };
          sources = {
            lines.layout.__raw = defaultPickerLayout;
            explorer = {
              diagnostics = false;
              win = {
                input.keys."<Esc>" = {
                  __unkeyed-1 = "focus_list";
                  mode = ["n" "i"];
                };
                list.keys = {
                  "<Esc>" = false;
                  "c" = "explorer_close";
                  "R" = "explorer_update";
                  ">" = "explorer_up";
                };
              };
            };
          };
          formatters.file = {
            filename_first = true;
            truncate = 80;
          };
          actions = lib.optionalAttrs neovim.full {
            sidekick_send.__raw = ''
              function(...)
                return require("sidekick.cli.picker.snacks").send(...)
              end
            '';
          };
          win = lib.optionalAttrs neovim.full {
            input.keys."<M-a>" = {
              __unkeyed-1 = "sidekick_send";
              mode = ["n" "i"];
            };
          };
        };
        profiler.enabled = false;
        quickfile.enabled = false;
        rename.enabled = false;
        scope.enabled = false;
        scratch.enabled = false;
        scroll.enabled = false;
        statuscolumn = {
          enabled = true;
          left = ["mark" "sign"]; # diagnostics, todo-comments, marks
          right = ["fold" "git"]; # folds and git signs next to the code
        };
        terminal = {
          enabled = true;
          shell = "fish";
          win = {
            position = "float";
            width = 0.95;
            height = 0.85;
            border = "rounded";
            wo.winblend = 0;
          };
        };
        toggle.enabled = true;
        util.enabled = false;
        win.enabled = false;
        words.enabled = true;
        zen.enabled = false;
      };
    };

    colorizer = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        filetypes = ["*"];
        user_default_options = {
          names = false;
          RGB = true;
          RGBA = true;
          RRGGBB = true;
          RRGGBBAA = true;
          AARRGGBB = false;
          rgb_fn = true;
          hsl_fn = true;
        };
      };
    };

    visual-whitespace = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["ModeChanged *:[vV\22]"];
      };
      settings = {
        enabled = true;
        highlight = {
          link = "Visual";
          default = true;
        };
        match_types = {
          space = true;
          tab = true;
          nbsp = true;
          lead = false;
          trail = false;
        };
        list_chars = {
          space = "·";
          tab = "↦";
          nbsp = "␣";
          lead = "‹";
          trail = "›";
        };
        fileformat_chars = {
          unix = "↲";
          mac = "←";
          dos = "↙";
        };
      };
    };

    tiny-inline-diagnostic = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["DeferredUIEnter"];
      };
      settings = {
        preset = "modern";
        options.multilines.enabled = true;
      };
      luaConfig.post = ''
        if not vim.g.enable_inline_diagnostics then
          require("tiny-inline-diagnostic").disable()
        end
      '';
    };

    blink-indent = {
      enable = true;
      settings = {};
    };

    dropbar = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPre" "BufNewFile"];
      };
    };
  };
}
