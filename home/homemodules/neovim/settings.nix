{
  config,
  lib,
  neovim,
  color,
  ...
}: let
  # Build floating ToggleTerm helpers for rmpc + any host-defined extraTerminals
  mkTerminalLua = name: cmd: ''
    local term_${name} = Terminal:new({
      cmd = ${builtins.toJSON cmd},
      hidden = true,
      close_on_exit = true,
      auto_scroll = false,
      direction = "float",
    })
    vim.g["toggle_${name}"] = function()
      term_${name}:toggle()
    end
  '';

  extraTerminalsLua = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: term: mkTerminalLua name term.cmd) neovim.extraTerminals
  );
in {
  globals = {
    mapleader = " ";
    maplocalleader = ",";
    tex_flavor = "latex";
    enable_inline_diagnostics = false;
    disable_autoformat = false;
    disable_autolint = false;
  };

  opts = {
    showmode = false; # Status line already shows this
    backspace = ["indent" "eol" "start"];
    termguicolors = true; # Required by multiple plugins
    hidden = true; # Don't unload buffers immediately (required for terminal persistence)
    mouse = "a";
    completeopt = ["menuone" "noselect" "noinsert"];
    timeoutlen = 50; # Controls which-key delay
    pumheight = 0;
    formatexpr = "v:lua.require('conform').formatexpr()";
    laststatus = 3; # Global statusline
    winblend = 30; # Floating popup transparency
    winborder = "rounded";
    sessionoptions = ["buffers" "curdir" "folds" "globals" "help" "skiprtp" "tabpages" "winsize"];
    diffopt = ["internal" "filler" "closeoff" "indent-heuristic" "inline:char" "linematch:60"];
    showtabline = 2;
    conceallevel = 2;

    # Cursor
    ruler = true;
    number = true;
    relativenumber = true;
    signcolumn = "yes";
    cursorline = true;
    scrolloff = 10;

    # Folding
    foldcolumn = "0";
    foldlevel = 99;
    foldlevelstart = 99;
    foldenable = true;

    # Files
    encoding = "utf-8";
    fileencoding = "utf-8";
    undofile = true;
    undodir = "${config.home.homeDirectory}/.vim/undo";
    undolevels = 10000;
    confirm = true;

    # Search
    incsearch = true;
    hlsearch = true;
    ignorecase = true;
    smartcase = true;
    grepprg = "rg --vimgrep";
    grepformat = "%f:%l:%c:%m";

    # Indentation
    autoindent = true;
    smartindent = true;
    cindent = false;
    smarttab = true;
    expandtab = true;
    shiftwidth = 4;
    tabstop = 4;
    softtabstop = 4;

    splitbelow = true;
    splitright = true;
  };

  filetype.extension = {
    vert = "vert";
    frag = "frag";
  };

  diagnostic.settings = {
    virtual_text = false;
    float.border = "rounded";
  };

  userCommands = {
    ToggleInlineDiagnostics = {
      desc = "Toggle inline diagnostics";
      command.__raw = ''
        function()
          vim.g.enable_inline_diagnostics = not vim.g.enable_inline_diagnostics
          vim.diagnostic.config({
            virtual_text = vim.g.enable_inline_diagnostics,
            float = { border = "rounded" },
          })
          vim.notify((vim.g.enable_inline_diagnostics and "Enabled" or "Disabled") .. " inline diagnostics")
        end
      '';
    };

    ToggleAutoformat = {
      desc = "Toggle autoformat-on-save";
      command.__raw = ''
        function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify((vim.g.disable_autoformat and "Disabled" or "Enabled") .. " autoformat-on-save")
        end
      '';
    };

    ToggleAutoLint = {
      desc = "Toggle autolint-on-save";
      command.__raw = ''
        function()
          vim.g.disable_autolint = not vim.g.disable_autolint
          if vim.g.disable_autolint then
            vim.diagnostic.reset()
          end
          vim.notify((vim.g.disable_autolint and "Disabled" or "Enabled") .. " autolint-on-save")
        end
      '';
    };

    LspInspect = {
      desc = "Print active LSP clients";
      command.__raw = ''
        function()
          vim.notify(vim.inspect(vim.lsp.get_clients()))
        end
      '';
    };
  };

  autoCmd = [
    {
      desc = "Lint the file if autolint is enabled";
      event = ["BufWritePost"];
      callback.__raw = ''
        function()
          if not vim.g.disable_autolint then
            local ok, lint = pcall(require, "lint")
            if ok then
              lint.try_lint()
            end
          end
        end
      '';
    }
    {
      desc = "Highlight yanked regions";
      event = ["TextYankPost"];
      callback.__raw = "function() vim.highlight.on_yank() end";
    }
    {
      desc = "Resize splits when Neovim is resized by the WM";
      event = ["VimResized"];
      callback.__raw = ''
        function()
          local current_tab = vim.fn.tabpagenr()
          vim.cmd("tabdo wincmd =")
          vim.cmd("tabnext " .. current_tab)
        end
      '';
    }
    {
      desc = "Disable conceal in JSON files";
      event = ["FileType"];
      pattern = ["json" "jsonc" "json5"];
      callback.__raw = "function() vim.opt_local.conceallevel = 0 end";
    }
  ];

  extraConfigLua = ''
    -- Work around diagnostics published past EOF (texlab emits one on the line
    -- after the last line, e.g. line index 457 of a 457-line preamble.tex).
    -- vim.diagnostic's underline handler then calls nvim_buf_get_lines out of
    -- range and throws "Index out of bounds", which also sets BF_READERR on the
    -- buffer and makes every :w prompt "Overwrite existing file ...?".
    do
      local diagnostic = require("vim.diagnostic")
      local orig_set = diagnostic.set

      diagnostic.set = function(namespace, bufnr, diagnostics, opts)
        if bufnr == nil or bufnr == 0 then
          bufnr = vim.api.nvim_get_current_buf()
        end
        if not vim.api.nvim_buf_is_valid(bufnr) then
          return orig_set(namespace, bufnr, diagnostics, opts)
        end

        local last = vim.api.nvim_buf_line_count(bufnr) - 1
        local filtered = {}

        for _, d in ipairs(diagnostics or {}) do
          local lnum = d.lnum
          if type(lnum) == "number" and lnum >= 0 and lnum <= last then
            local end_lnum = math.max(lnum, math.min(d.end_lnum or lnum, last))

            local start_line = vim.api.nvim_buf_get_lines(bufnr, lnum, lnum + 1, true)[1] or ""
            local end_line = start_line
            if end_lnum ~= lnum then
              end_line = vim.api.nvim_buf_get_lines(bufnr, end_lnum, end_lnum + 1, true)[1] or ""
            end

            d.lnum = lnum
            d.col = math.max(0, math.min(d.col or 0, #start_line))
            d.end_lnum = end_lnum
            d.end_col = math.max(d.col, math.min(d.end_col or d.col, #end_line))

            filtered[#filtered + 1] = d
          end
        end

        return orig_set(namespace, bufnr, filtered, opts)
      end
    end

    -- Allow navigating popupmenu completion with Up/Down
    function _G.get_wildmenu_key(key_wildmenu, key_regular)
      return vim.fn.wildmenumode() ~= 0 and key_wildmenu or key_regular
    end
    vim.api.nvim_set_keymap("c", "<Down>", 'v:lua.get_wildmenu_key("<right>", "<down>")', { expr = true })
    vim.api.nvim_set_keymap("c", "<Up>", 'v:lua.get_wildmenu_key("<left>", "<up>")', { expr = true })

    -- Floating terminal helpers (lazy-initialized on first toggle)
    do
      local function mk_toggle(cmd)
        local term = nil
        return function()
          if not term then
            local Terminal = require("toggleterm.terminal").Terminal
            term = Terminal:new({
              cmd = cmd,
              hidden = true,
              close_on_exit = true,
              auto_scroll = false,
              direction = "float",
            })
          end
          term:toggle()
        end
      end

      vim.g.toggle_rmpc = mk_toggle("rmpc")
      ${lib.concatStringsSep "\n      " (
      lib.mapAttrsToList (name: term: ''vim.g["toggle_${name}"] = mk_toggle(${builtins.toJSON term.cmd})'') neovim.extraTerminals
    )}
    end
  '';

  extraConfigLuaPost = ''
    if vim.g.neovide then
      vim.g.neovide_cursor_animate_command_line = true
      vim.g.neovide_cursor_animate_in_insert_mode = true
      vim.g.neovide_hide_mouse_when_typing = true
      vim.g.neovide_padding_top = 0
      vim.g.neovide_padding_bottom = 0
      vim.g.neovide_padding_right = 0
      vim.g.neovide_padding_left = 0
      vim.g.neovide_refresh_rate = ${toString neovim.neovideRefreshRate}
      vim.g.neovide_floating_corner_radius = 0.0
      vim.o.guifont = "${color.font}:h${toString neovim.fontSize}:Medium"
    end
  '';
}
