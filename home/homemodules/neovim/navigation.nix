{...}: {
  plugins = {
    neo-tree = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["Neotree"];
      };
      settings = {
        use_default_mappings = false;
        popup_border_style = "rounded";
        enable_git_status = true;
        enable_diagnostics = false;
        open_files_do_not_replace_types = ["terminal" "trouble" "qf"];

        default_component_configs.container.enable_character_fade = true;

        filesystem = {
          bind_to_cwd = true;
          cwd_target.sidebar = "global";
          filtered_items.visible = false; # Toggle with "H"
          follow_current_file = {
            enabled = true;
            leave_dirs_open = false;
          };
        };

        buffers.follow_current_file = {
          enabled = true;
          leave_dirs_open = false;
        };

        window = {
          position = "left";
          mappings = {
            "<CR>" = "open";
            "c" = "close_node";
            "R" = "refresh";
            "q" = "close_window";
            "i" = "show_file_details";
            "r" = "rename";
            "d" = "delete";
            "x" = "cut_to_clipboard";
            "y" = "copy_to_clipboard";
            "p" = "paste_from_clipboard";
            "a" = "add";
            "." = "set_root";
            ">" = "navigate_up";
            "H" = "toggle_hidden";
            "<Esc>" = "cancel";
            "/" = "fuzzy_finder";
            "?" = "show_help";
          };
        };
      };
    };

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
