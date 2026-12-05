{
  lib,
  neovim,
  ...
}: let
  disabledMappings = map (mapping: {
    mode = ["n" "v"];
    key = mapping;
    action = "<Nop>";
  }) [
    # I only use f/F with flash (s is used by mini.surround)
    "S"
    "t"
    "T"
    "H"
    "L"
    # ;/, are free for localleader and matching parens
    ","
    ";"
    # Use Snacks picker on "/" instead of backwards search
    "?"
  ];

  noLeader = [
    # Cursor movement
    {
      mode = "n";
      key = "j";
      action = "v:count == 0 ? 'gj' : 'j'";
      options = {
        desc = "Move Cursor Down";
        expr = true;
      };
    }
    {
      mode = "n";
      key = "<Down>";
      action = "v:count == 0 ? 'gj' : 'j'";
      options = {
        desc = "Move Cursor Down";
        expr = true;
      };
    }
    {
      mode = "n";
      key = "k";
      action = "v:count == 0 ? 'gk' : 'k'";
      options = {
        desc = "Move Cursor Up";
        expr = true;
      };
    }
    {
      mode = "n";
      key = "<Up>";
      action = "v:count == 0 ? 'gk' : 'k'";
      options = {
        desc = "Move Cursor Up";
        expr = true;
      };
    }
    {
      mode = "n";
      key = "H";
      action = "^";
      options.desc = "Move Cursor to Line Start";
    }
    {
      mode = "n";
      key = "L";
      action = "$";
      options.desc = "Move Cursor to Line End";
    }

    # Window resize
    {
      mode = "n";
      key = "<C-h>";
      action = "<cmd>vertical resize -2<cr>";
      options.desc = "Decrease Window Width";
    }
    {
      mode = "n";
      key = "<C-l>";
      action = "<cmd>vertical resize +2<cr>";
      options.desc = "Increase Window Width";
    }
    {
      mode = "n";
      key = "<C-j>";
      action = "<cmd>resize -2<cr>";
      options.desc = "Decrease Window Height";
    }
    {
      mode = "n";
      key = "<C-k>";
      action = "<cmd>resize +2<cr>";
      options.desc = "Increase Window Height";
    }

    # Move lines in insert mode (normal/visual handled by mini.move)
    {
      mode = "i";
      key = "<M-j>";
      action = "<Esc><cmd>m .+1<cr>==gi";
      options.desc = "Move Line Down";
    }
    {
      mode = "i";
      key = "<M-k>";
      action = "<Esc><cmd>m .-2<cr>==gi";
      options.desc = "Move Line Up";
    }

    # Save buffers
    {
      mode = ["n" "i" "v"];
      key = "<C-s>";
      action = "<cmd>w<cr>";
      options.desc = "Save Buffer";
    }
    {
      mode = ["n" "i" "v"];
      key = "<C-S-s>";
      action = "<cmd>wa<cr>";
      options.desc = "Save All Buffers";
    }

    # Indentation
    {
      mode = "v";
      key = "<";
      action = "<gv";
      options.desc = "Outdent";
    }
    {
      mode = "n";
      key = "<";
      action = "v<<Esc>";
      options.desc = "Outdent";
    }
    {
      mode = "v";
      key = ">";
      action = ">gv";
      options.desc = "Indent";
    }
    {
      mode = "n";
      key = ">";
      action = "v><Esc>";
      options.desc = "Indent";
    }

    # Centered jumping
    {
      mode = "n";
      key = "<C-d>";
      action = "<C-d>zz";
      options.desc = "Jump Down (Centered)";
    }
    {
      mode = "n";
      key = "<C-u>";
      action = "<C-u>zz";
      options.desc = "Jump Up (Centered)";
    }
    {
      mode = "n";
      key = "n";
      action = "nzzzv";
      options.desc = "Next Match (Centered)";
    }
    {
      mode = "n";
      key = "N";
      action = "Nzzzv";
      options.desc = "Previous Match (Centered)";
    }

    # Delete word
    {
      mode = "i";
      key = "<C-BS>";
      action = "<C-w>";
      options.desc = "Delete Previous Word";
    }
    {
      mode = "i";
      key = "<M-BS>";
      action = "<C-w>";
      options.desc = "Delete Previous Word";
    }

    # Clipboard
    {
      mode = "i";
      key = "<C-S-v>";
      action = "<Esc>\"+pi";
      options.desc = "Paste";
    }
    {
      mode = "i";
      key = "<C-v>";
      action = "<Esc>\"+pi";
      options.desc = "Paste";
    }
    {
      mode = "v";
      key = "<C-S-c>";
      action = "\"+y";
      options.desc = "Copy";
    }
    {
      mode = ["n" "i"];
      key = "<C-p>";
      action = "<cmd>YankyRingHistory<cr>";
      options.desc = "Paste (Yanky)";
    }
    {
      mode = "n";
      key = "<C-S-p>";
      action = "<cmd>YankyClearHistory<cr>";
      options.desc = "Clear Yanky History";
    }

    # Various
    {
      mode = "n";
      key = "<C-S-h>";
      action = "<cmd>nohlsearch<cr>";
      options.desc = "Clear Search Highlights";
    }
    {
      mode = "n";
      key = "K";
      action = "<cmd>lua vim.lsp.buf.hover()<cr>";
      options.desc = "LSP Hover";
    }
    {
      mode = "n";
      key = "/";
      action = "<cmd>lua Snacks.picker.lines()<cr>";
      options.desc = "Find in Buffer";
    }
    {
      mode = ["n" "v"];
      key = ";";
      action = "%";
      options.desc = "Matching ()[]<>";
    }
    {
      mode = "n";
      key = "]]";
      action = "<cmd>lua Snacks.words.jump(vim.v.count1)<cr>";
      options.desc = "Next Reference";
    }
    {
      mode = "n";
      key = "[[";
      action = "<cmd>lua Snacks.words.jump(-vim.v.count1)<cr>";
      options.desc = "Previous Reference";
    }
    {
      mode = ["n" "i" "t"];
      key = "<C-/>";
      action.__raw = ''
        function()
          Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 20 } })
        end
      '';
      options.desc = "Toggle Terminal";
    }
    {
      mode = "n";
      key = "<C-c>";
      action = "gcc";
      options = {
        desc = "Toggle Comment Line";
        remap = true;
      };
    }
    {
      mode = "x";
      key = "<C-c>";
      action = "gc";
      options = {
        desc = "Toggle Comment Selection";
        remap = true;
      };
    }
  ];

  floatTermWin = ''{ position = "float", width = 0.95, height = 0.85, border = "rounded", wo = { winblend = 0 } }'';

  extraTerminalKeymaps = lib.flatten (
    lib.mapAttrsToList (name: term:
      lib.optional (term.key != null) {
        mode = "n";
        key = term.key;
        action.__raw = ''
          function()
            Snacks.terminal.toggle(${builtins.toJSON term.cmd}, { win = ${floatTermWin} })
          end
        '';
        options.desc = term.desc;
      })
    neovim.extraTerminals
  );

  leader =
    [
      {
        mode = "n";
        key = "<leader>e";
        action = "<cmd>lua Snacks.explorer()<cr>";
        options.desc = "Toggle Explorer";
      }
      {
        mode = "n";
        key = "<leader>E";
        action.__raw = ''
          function()
            local explorers = Snacks.picker.get({ source = "explorer" })
            if #explorers > 0 then
              explorers[1]:focus()
            else
              Snacks.explorer.open()
            end
          end
        '';
        options.desc = "Focus Explorer";
      }
      {
        mode = "n";
        key = "<leader>n";
        action.__raw = ''function() require("dropbar.api").pick() end'';
        options.desc = "Pick Breadcrumb (Dropbar)";
      }
      {
        mode = "n";
        key = "<leader>p";
        action = "<cmd>lua Snacks.picker.pickers()<cr>";
        options.desc = "Show Pickers";
      }
      {
        mode = "n";
        key = "<leader>N";
        action = "<cmd>lua Snacks.picker.notifications()<cr>";
        options.desc = "Notifications Picker";
      }
      {
        mode = "n";
        key = "<leader>R";
        action = "<cmd>lua Snacks.picker.resume()<cr>";
        options.desc = "Last Picker";
      }
      {
        mode = "n";
        key = "<leader>r";
        action.__raw = ''
          function()
            Snacks.terminal.toggle("rmpc", { win = ${floatTermWin} })
          end
        '';
        options.desc = "Show Rmpc";
      }
      {
        mode = "n";
        key = "<leader>i";
        action = "<cmd>lua Snacks.picker.icons()<cr>";
        options.desc = "Icons Picker";
      }
      {
        mode = "n";
        key = "<leader>;";
        action = "<cmd>lua Snacks.picker.command_history()<cr>";
        options.desc = "Command History";
      }
      {
        mode = "n";
        key = "<leader>:";
        action = "<cmd>lua Snacks.picker.commands()<cr>";
        options.desc = "Commands Picker";
      }
      {
        mode = "n";
        key = "<leader>m";
        action = "<cmd>lua Snacks.picker.marks()<cr>";
        options.desc = "Marks Picker";
      }
      {
        mode = "n";
        key = "<leader>j";
        action = "<cmd>lua Snacks.picker.jumps()<cr>";
        options.desc = "Jumps Picker";
      }
      {
        mode = "n";
        key = "<leader>d";
        action = "<cmd>lua Snacks.picker.todo_comments()<cr>";
        options.desc = "List TODOs";
      }
      {
        mode = "n";
        key = "<leader>/";
        action = "<cmd>lua Snacks.picker.grep()<cr>";
        options.desc = "Find in Project";
      }
      {
        mode = ["n" "x"];
        key = "<leader>S";
        action.__raw = ''
          function()
            require("grug-far").open({ transient = true })
          end
        '';
        options.desc = "Search & Replace (GrugFar)";
      }
      {
        mode = "n";
        key = "<leader>Q";
        action = "<cmd>lua Snacks.picker.qflist()<cr>";
        options.desc = "Quickfix History";
      }
      {
        mode = "n";
        key = "<leader>y";
        action = "<cmd>Yazi<cr>";
        options.desc = "Toggle Yazi";
      }
    ]
    ++ extraTerminalKeymaps;

  leaderAi = lib.optionals neovim.full [
    {
      mode = "n";
      key = "<leader>aa";
      action.__raw = ''function() require("sidekick.cli").toggle({ name = "antigravity", focus = true }) end'';
      options.desc = "Toggle Antigravity CLI";
    }
    {
      mode = "n";
      key = "<leader>as";
      action.__raw = ''function() require("sidekick.cli").select() end'';
      options.desc = "Select AI CLI";
    }
    {
      mode = ["n" "x"];
      key = "<leader>at";
      action.__raw = ''function() require("sidekick.cli").send({ msg = "{this}" }) end'';
      options.desc = "Send This";
    }
    {
      mode = "n";
      key = "<leader>af";
      action.__raw = ''function() require("sidekick.cli").send({ msg = "{file}" }) end'';
      options.desc = "Send File";
    }
    {
      mode = "x";
      key = "<leader>av";
      action.__raw = ''function() require("sidekick.cli").send({ msg = "{selection}" }) end'';
      options.desc = "Send Visual Selection";
    }
    {
      mode = ["n" "x"];
      key = "<leader>ap";
      action.__raw = ''function() require("sidekick.cli").prompt() end'';
      options.desc = "Select Prompt";
    }
    {
      mode = "n";
      key = "<leader>ad";
      action.__raw = ''function() require("sidekick.cli").close() end'';
      options.desc = "Detach CLI Session";
    }
    {
      mode = ["n" "t" "i" "x"];
      key = "<C-.>";
      action.__raw = ''function() require("sidekick.cli").focus() end'';
      options.desc = "Focus Sidekick CLI";
    }
  ];

  leaderFile = [
    {
      mode = "n";
      key = "<leader>ff";
      action = "<cmd>lua Snacks.picker.files()<cr>";
      options.desc = "Find File";
    }
    {
      mode = "n";
      key = "<leader>fl";
      action = "<cmd>lua Snacks.picker.recent()<cr>";
      options.desc = "Last Files";
    }
    {
      mode = "n";
      key = "<leader>fr";
      action = "<cmd>edit!<cr>";
      options.desc = "Reload File";
    }
    {
      mode = "n";
      key = "<leader>fu";
      action = "<cmd>lua Snacks.picker.undo()<cr>";
      options.desc = "Undo Picker";
    }
    {
      mode = "n";
      key = "<leader>fc";
      action = "<cmd>edit ~/.config/nvim/init.lua<cr>";
      options.desc = "Open NeoVim Config";
    }
    {
      mode = "n";
      key = "<leader>fn";
      action = "<cmd>enew<cr>";
      options.desc = "New File";
    }
    {
      mode = "n";
      key = "<leader>fs";
      action.__raw = ''
        function()
          local filename = vim.fn.input("Enter Filename: ")
          if filename ~= "" then
            vim.cmd("write " .. filename)
          end
        end
      '';
      options.desc = "Save File";
    }
  ];

  leaderHelp = [
    {
      mode = "n";
      key = "<leader>hk";
      action = "<cmd>lua Snacks.picker.keymaps()<cr>";
      options.desc = "Keymaps Picker";
    }
    {
      mode = "n";
      key = "<leader>hm";
      action = "<cmd>lua Snacks.picker.man()<cr>";
      options.desc = "Manpages Picker";
    }
    {
      mode = "n";
      key = "<leader>hh";
      action = "<cmd>lua Snacks.picker.help()<cr>";
      options.desc = "Helptags Picker";
    }
    {
      mode = "n";
      key = "<leader>hdd";
      action = "<cmd>DevDocs get<cr>";
      options.desc = "Open Devdocs in Split";
    }
    {
      mode = "n";
      key = "<leader>hdi";
      action = "<cmd>DevDocs install<cr>";
      options.desc = "Install Devdocs";
    }
    {
      mode = "n";
      key = "<leader>hdD";
      action = "<cmd>DevDocs delete<cr>";
      options.desc = "Delete Devdocs";
    }
  ];

  leaderQuit = [
    {
      mode = "n";
      key = "<leader>qq";
      action = "<cmd>quitall<cr>";
      options.desc = "Quit";
    }
    {
      mode = "n";
      key = "<leader>qQ";
      action = "<cmd>quitall!<cr>";
      options.desc = "Force Quit";
    }
  ];

  leaderSession = [
    {
      mode = "n";
      key = "<leader>sl";
      action = "<cmd>Persisted select<cr>";
      options.desc = "Restore Session";
    }
    {
      mode = "n";
      key = "<leader>ss";
      action = "<cmd>Persisted save<cr>";
      options.desc = "Save Session";
    }
    {
      mode = "n";
      key = "<leader>sd";
      action = "<cmd>Persisted delete<cr>";
      options.desc = "Delete Session";
    }
  ];

  leaderBuffers = [
    {
      mode = "n";
      key = "<leader>bb";
      action = "<cmd>lua Snacks.picker.buffers()<cr>";
      options.desc = "Buffers Picker";
    }
    {
      mode = "n";
      key = "<leader><Space>";
      action = "<cmd>lua Snacks.picker.buffers()<cr>";
      options.desc = "Buffers Picker";
    }
    {
      mode = "n";
      key = "<leader>bn";
      action = "<cmd>bnext<cr>";
      options.desc = "Next Buffer";
    }
    {
      mode = "n";
      key = "<leader>bp";
      action = "<cmd>bprevious<cr>";
      options.desc = "Previous Buffer";
    }
    {
      mode = "n";
      key = "<leader>bN";
      action = "<cmd>enew<cr>";
      options.desc = "New Buffer";
    }
    {
      mode = "n";
      key = "<leader>bd";
      action = "<cmd>lua Snacks.bufdelete()<cr>";
      options.desc = "Close Buffer";
    }
  ];

  leaderTabs = [
    {
      mode = "n";
      key = "<leader>Tn";
      action = "<cmd>tabnext<cr>";
      options.desc = "Next Tabpage";
    }
    {
      mode = "n";
      key = "<leader>Tp";
      action = "<cmd>tabprevious<cr>";
      options.desc = "Previous Tabpage";
    }
    {
      mode = "n";
      key = "<leader>TN";
      action = "<cmd>tabnew<cr>";
      options.desc = "New Tabpage";
    }
    {
      mode = "n";
      key = "<leader>Td";
      action = "<cmd>tabclose<cr>";
      options.desc = "Close Tabpage";
    }
  ];

  leaderWindows = [
    {
      mode = "n";
      key = "<leader>wd";
      action = "<C-w>c";
      options.desc = "Close Window";
    }
    {
      mode = "n";
      key = "<leader>ws";
      action = "<C-w>s";
      options.desc = "Split Horizontally";
    }
    {
      mode = "n";
      key = "<leader>wv";
      action = "<C-w>v";
      options.desc = "Split Vertically";
    }
    {
      mode = "n";
      key = "<leader>w=";
      action = "<C-w>=";
      options.desc = "Balance Windows";
    }
    {
      mode = "n";
      key = "<leader>wh";
      action = "<C-w>h";
      options.desc = "Goto Left Window";
    }
    {
      mode = "n";
      key = "<leader>wl";
      action = "<C-w>l";
      options.desc = "Goto Right Window";
    }
    {
      mode = "n";
      key = "<leader>wj";
      action = "<C-w>j";
      options.desc = "Goto Bottom Window";
    }
    {
      mode = "n";
      key = "<leader>wk";
      action = "<C-w>k";
      options.desc = "Goto Top Window";
    }
    {
      mode = "n";
      key = "<leader>ww";
      action = "<cmd>lua vim.api.nvim_set_current_win(require('window-picker').pick_window() or vim.api.nvim_get_current_win())<cr>";
      options.desc = "Jump to Window";
    }
    {
      mode = "n";
      key = "<leader>wm";
      action = "<cmd>WinShift<cr>";
      options.desc = "Move Window";
    }
  ];

  leaderGit = [
    {
      mode = "n";
      key = "<leader>gg";
      action = "<cmd>lua Snacks.lazygit.open()<cr>";
      options.desc = "LazyGit";
    }
    {
      mode = "n";
      key = "<leader>gm";
      action = "<cmd>lua Snacks.git.blame_line()<cr>";
      options.desc = "Git Blame";
    }
    {
      mode = "n";
      key = "<leader>gs";
      action = "<cmd>lua Snacks.picker.git_status()<cr>";
      options.desc = "Git Status";
    }
    {
      mode = "n";
      key = "<leader>gl";
      action = "<cmd>lua Snacks.picker.git_log()<cr>";
      options.desc = "Git Log";
    }
    {
      mode = "n";
      key = "<leader>gb";
      action = "<cmd>lua Snacks.picker.git_branches()<cr>";
      options.desc = "Git Branches";
    }
    {
      mode = "n";
      key = "<leader>gf";
      action = "<cmd>lua Snacks.picker.git_log_file()<cr>";
      options.desc = "Git File History";
    }
    {
      mode = "n";
      key = "<leader>gd";
      action = "<cmd>CodeDiff<cr>";
      options.desc = "Git CodeDiff";
    }
    {
      mode = "n";
      key = "<leader>gh";
      action = "<cmd>CodeDiff history<cr>";
      options.desc = "Git CodeDiff History";
    }
    {
      mode = "v";
      key = "<leader>gh";
      action = ":CodeDiff history<cr>";
      options.desc = "Git CodeDiff Line History";
    }
    {
      mode = "n";
      key = "<leader>gu";
      action = "<cmd>Unified<cr>";
      options.desc = "Git Unified Diff";
    }
    {
      mode = "n";
      key = "<leader>gt";
      action = "<cmd>Gitsigns toggle_word_diff<cr>";
      options.desc = "Toggle Word Diff";
    }
  ];

  leaderCode = [
    {
      mode = "n";
      key = "<leader>cf";
      action = "<cmd>lua require('conform').format()<cr>";
      options.desc = "Format Buffer";
    }
    {
      mode = "n";
      key = "<leader>cd";
      action = "<cmd>lua vim.diagnostic.open_float()<cr>";
      options.desc = "Line Diagnostics";
    }
    {
      mode = "n";
      key = "<leader>cD";
      action = "<cmd>lua Snacks.picker.diagnostics()<cr>";
      options.desc = "List Diagnostics";
    }
    {
      mode = "n";
      key = "<leader>cr";
      action = "<cmd>lua vim.lsp.buf.rename()<cr>";
      options.desc = "Rename Symbol";
    }
    {
      mode = "n";
      key = "<leader>ca";
      action = "<cmd>lua vim.lsp.buf.code_action()<cr>";
      options.desc = "Code Actions";
    }
    {
      mode = "n";
      key = "<leader>cc";
      action = "<cmd>Neogen<cr>";
      options.desc = "Generate Doc Comment";
    }

    # Toggles (boolean state toggles are registered via Snacks.toggle in extraConfigLuaPost)
    {
      mode = "n";
      key = "<leader>tt";
      action = "<cmd>Trouble diagnostics toggle focus=false win.position=bottom<cr>";
      options.desc = "Trouble Diagnostics";
    }
    {
      mode = "n";
      key = "<leader>tT";
      action.__raw = ''
        function()
          Snacks.terminal.toggle(nil, { env = { SNACKS_FLOAT_TERM = "1" }, win = ${floatTermWin} })
        end
      '';
      options.desc = "Floating Terminal";
    }
    {
      mode = "n";
      key = "<leader>tD";
      action = "<cmd>Trouble todo toggle focus=false win.position=bottom<cr>";
      options.desc = "Toggle TODOs";
    }
    {
      mode = "n";
      key = "<leader>ts";
      action = "<cmd>Trouble symbols toggle focus=false win.position=bottom<cr>";
      options.desc = "Trouble Symbols";
    }

    # GoTo
    {
      mode = "n";
      key = "<leader>cgh";
      action = "<cmd>ClangdSwitchSourceHeader<cr>";
      options.desc = "Switch C/C++ Source/Header";
    }
    {
      mode = "n";
      key = "<leader>cgr";
      action = "<cmd>lua Snacks.picker.lsp_references()<cr>";
      options.desc = "LSP References";
    }
    {
      mode = "n";
      key = "<leader>cgd";
      action = "<cmd>lua Snacks.picker.lsp_definitions()<cr>";
      options.desc = "LSP Definitions";
    }
    {
      mode = "n";
      key = "<leader>cgi";
      action = "<cmd>lua Snacks.picker.lsp_implementations()<cr>";
      options.desc = "LSP Implementations";
    }
    {
      mode = "n";
      key = "<leader>cgt";
      action = "<cmd>lua Snacks.picker.lsp_type_definitions()<cr>";
      options.desc = "LSP Type Definitions";
    }
    {
      mode = "n";
      key = "<leader>cge";
      action = "<cmd>lua vim.diagnostic.jump({ count = 1, float = true })<cr>";
      options.desc = "Next Diagnostic";
    }
    {
      mode = "n";
      key = "<C-e>";
      action = "<cmd>lua vim.diagnostic.jump({ count = 1, float = true })<cr>";
      options.desc = "Next Diagnostic";
    }
    {
      mode = "n";
      key = "<leader>cgE";
      action = "<cmd>lua vim.diagnostic.jump({ count = -1, float = true })<cr>";
      options.desc = "Previous Diagnostic";
    }
    {
      mode = "n";
      key = "<C-S-e>";
      action = "<cmd>lua vim.diagnostic.jump({ count = -1, float = true })<cr>";
      options.desc = "Previous Diagnostic";
    }
    {
      mode = "n";
      key = "<C-q>";
      action = "<cmd>cnext<cr>";
      options.desc = "Next Quickfix Item";
    }
    {
      mode = "n";
      key = "<leader>cgq";
      action = "<cmd>cnext<cr>";
      options.desc = "Next Quickfix Item";
    }
    {
      mode = "n";
      key = "<C-S-q>";
      action = "<cmd>cprevious<cr>";
      options.desc = "Previous Quickfix Item";
    }
    {
      mode = "n";
      key = "<leader>cgQ";
      action = "<cmd>cprevious<cr>";
      options.desc = "Previous Quickfix Item";
    }
  ];
in {
  keymaps = builtins.concatLists [
    disabledMappings
    noLeader
    leader
    leaderAi
    leaderFile
    leaderHelp
    leaderQuit
    leaderSession
    leaderBuffers
    leaderTabs
    leaderWindows
    leaderGit
    leaderCode
  ];

  # Register which-key group labels declaratively
  plugins.which-key.settings.spec =
    [
      {
        __unkeyed-1 = "s";
        group = "surround";
        mode = ["n" "x"];
      }
      {
        __unkeyed-1 = "<leader>f";
        group = "file";
      }
      {
        __unkeyed-1 = "<leader>h";
        group = "help";
      }
      {
        __unkeyed-1 = "<leader>hd";
        group = "devdocs";
      }
      {
        __unkeyed-1 = "<leader>q";
        group = "quit";
      }
      {
        __unkeyed-1 = "<leader>s";
        group = "session";
      }
      {
        __unkeyed-1 = "<leader>b";
        group = "buffer";
      }
      {
        __unkeyed-1 = "<leader>T";
        group = "tab";
      }
      {
        __unkeyed-1 = "<leader>w";
        group = "window";
      }
      {
        __unkeyed-1 = "<leader>g";
        group = "git";
      }
      {
        __unkeyed-1 = "<leader>c";
        group = "code";
      }
      {
        __unkeyed-1 = "<leader>cg";
        group = "goto";
      }
      {
        __unkeyed-1 = "<leader>t";
        group = "toggle";
      }
    ]
    ++ lib.optional neovim.full {
      __unkeyed-1 = "<leader>a";
      group = "ai";
      mode = ["n" "x"];
    };

  # Buffer-local filetype keymaps (replaces custom mylib.generators.toLuaKeymap)
  files = lib.mkIf neovim.full {
    "ftplugin/tex.lua".keymaps = [
      {
        mode = "n";
        key = "<localleader>t";
        action = "<cmd>VimtexTocToggle<cr>";
        options = {
          desc = "Vimtex ToC";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>c";
        action = "<cmd>VimtexCompile<cr>";
        options = {
          desc = "Vimtex Compile";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>C";
        action = "<cmd>VimtexClean!<cr>";
        options = {
          desc = "Vimtex Clean";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>v";
        action = "<cmd>VimtexView<cr>";
        options = {
          desc = "Vimtex View";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>I";
        action = "<cmd>VimtexInfo<cr>";
        options = {
          desc = "Vimtex Info";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>,";
        action = "<cmd>VimtexContextMenu<cr>";
        options = {
          desc = "Vimtex Context Menu";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>e";
        action = "<cmd>VimtexErrors<cr>";
        options = {
          desc = "Vimtex Errors";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>p";
        action = "<cmd>VimtexDocPackage<cr>";
        options = {
          desc = "Vimtex Package Docs";
          buffer = true;
        };
      }
    ];

    "ftplugin/markdown.lua".keymaps = [
      {
        mode = "n";
        key = "<localleader>t";
        action = "<cmd>Markview toggle<cr>";
        options = {
          desc = "Toggle Conceal";
          buffer = true;
        };
      }
      {
        mode = "n";
        key = "<localleader>s";
        action = "<cmd>Markview splitToggle<cr>";
        options = {
          desc = "Toggle Split";
          buffer = true;
        };
      }
    ];
  };

  extraConfigLuaPost = ''
    Snacks.toggle.option("wrap", { name = "Word Wrap" }):map("<leader>W")

    Snacks.toggle({
      name = "Inline Diagnostics",
      get = function()
        return vim.g.enable_inline_diagnostics
      end,
      set = function(state)
        vim.g.enable_inline_diagnostics = state
        if state then
          require("tiny-inline-diagnostic").enable()
        else
          require("tiny-inline-diagnostic").disable()
        end
      end,
    }):map("<leader>td")

    Snacks.toggle({
      name = "Format on Save",
      get = function()
        return not vim.g.disable_autoformat
      end,
      set = function(state)
        vim.g.disable_autoformat = not state
      end,
    }):map("<leader>tf")

    Snacks.toggle({
      name = "Lint on Save",
      get = function()
        return not vim.g.disable_autolint
      end,
      set = function(state)
        vim.g.disable_autolint = not state
        if not state then
          vim.diagnostic.reset()
        end
      end,
    }):map("<leader>tl")

    Snacks.toggle({
      name = "Indent Guides",
      get = function()
        return require("blink.indent").is_enabled()
      end,
      set = function(state)
        require("blink.indent").enable(state)
      end,
    }):map("<leader>ti")
  '';
}
