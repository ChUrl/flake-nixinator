{...}: {
  plugins = {
    yazi = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["DeferredUIEnter"];
      };
      settings = {
        open_for_directories = true;
        highlight_hovered_buffers_in_same_directory = false;
        integrations = {
          grep_in_directory.__raw = ''
            function(directory)
              Snacks.picker.grep({ dirs = { directory } })
            end
          '';
          picker_add_copy_relative_path_action = "snacks.picker";
        };
      };
    };

    flash = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.keys = ["f" "F"];
      };
    };

    trouble = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["Trouble"];
      };
    };

    todo-comments = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        signs = true;
        keywords = {
          FIX = {
            icon = " ";
            color = "error";
            alt = ["FIXME" "BUG" "FIXIT" "ISSUE"];
          };
          TODO = {
            icon = " ";
            color = "info";
            alt = [];
          };
          HACK = {
            icon = " ";
            color = "warning";
            alt = [];
          };
          WARN = {
            icon = " ";
            color = "warning";
            alt = ["WARNING" "XXX"];
          };
          PERF = {
            icon = " ";
            alt = ["OPTIM" "PERFORMANCE" "OPTIMIZE"];
          };
          NOTE = {
            icon = " ";
            color = "hint";
            alt = ["INFO"];
          };
          TEST = {
            icon = "⏲ ";
            color = "test";
            alt = ["TESTING" "PASSED" "FAILED"];
          };
        };
      };
    };

    toggleterm = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings = {
          cmd = ["ToggleTerm"];
          keys = ["<C-/>"];
        };
      };
      settings = {
        open_mapping = "[[<C-/>]]";
        autochdir = true;
        hide_numbers = true;
        shade_terminals = false;
        shading_factor = 30;
        start_in_insert = true;
        terminal_mappings = true;
        size = 20;
        persist_size = true;
        persist_mode = false;
        insert_mappings = true;
        close_on_exit = true;
        shell = "fish";
        direction = "horizontal";
        auto_scroll = true;
        float_opts = {
          border = "curved";
          width.__raw = "function() return math.floor(vim.o.columns * 0.95) end";
          height.__raw = "function() return math.floor(vim.o.lines * 0.85) end";
          winblend = 0;
        };
      };
    };

    yanky = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["YankyClearHistory" "YankyRingHistory"];
      };
    };

    persisted = {
      enable = true;
      settings = {
        silent = false;
        use_git_branch = false;
        autostart = false;
        autosave = false;
        autoload = false;
        follow_cwd = true;
        ignored_dirs = [
          "/"
          "~/"
          "~/Projects/"
        ];
      };
    };

    lastplace.enable = true;
    scope.enable = true;
    direnv.enable = true;

    devdocs = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["DevDocs"];
      };
    };
  };
}
