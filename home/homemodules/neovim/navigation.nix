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

    quicker = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["DeferredUIEnter"];
      };
      settings = {
        edit.enabled = true;
        keys = [
          {
            __unkeyed-1 = ">";
            __unkeyed-2.__raw = "function() require('quicker').expand({ before = 2, after = 2, add_to_existing = true }) end";
            desc = "Expand quickfix context";
          }
          {
            __unkeyed-1 = "<";
            __unkeyed-2.__raw = "function() require('quicker').collapse() end";
            desc = "Collapse quickfix context";
          }
        ];
      };
      luaConfig.post = ''
        -- Work around quicker.nvim issue #76: collapse embedded newlines (e.g.
        -- multiline VimTeX warnings) so Neovim doesn't render them as `^@` + indent.
        do
          local display = require("quicker.display")
          local orig_qftf = display.quickfixtextfunc
          display.quickfixtextfunc = function(info)
            local res = orig_qftf(info)
            if type(res) == "table" then
              for i, line in ipairs(res) do
                res[i] = line:gsub("[\r\n%z]+%s*", " ")
              end
            end
            return res
          end
        end
      '';
    };

    grug-far = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings = {
          event = ["DeferredUIEnter"];
          cmd = ["GrugFar" "GrugFarWithin"];
        };
      };
      settings.headerMaxWidth = 80;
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
