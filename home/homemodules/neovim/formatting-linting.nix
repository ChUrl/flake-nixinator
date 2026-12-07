{
  lib,
  neovim,
  ...
}: {
  plugins = {
    conform-nvim = {
      enable = true;
      autoInstall.enable = false;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        formatters_by_ft =
          {
            nix = ["alejandra"];
          }
          // lib.optionalAttrs neovim.full {
            c = ["clang-format"];
            h = ["clang-format"];
            cpp = ["clang-format"];
            hpp = ["clang-format"];
            clojure = ["cljfmt"];
            css = ["prettierd" "prettier"];
            html = ["prettierd" "prettier"];
            java = ["google-java-format"];
            javascript = ["prettierd" "prettier"];
            just = ["just"];
            lua = ["stylua"];
            make = ["bake"];
            markdown = ["prettierd" "prettier"];
            perl = ["perltidy"];
            python = ["black"];
            qml = ["qmlformat"];
            r = ["air"];
            rust = ["rustfmt"];
            svelte = ["prettierd" "prettier"];
            toml = ["tombi"];
            typescript = ["prettierd" "prettier"];
            typst = ["typstyle"];
          };

        default_format_opts = {
          lsp_format = "fallback";
          stop_after_first = true;
        };

        format_after_save.__raw = ''
          function(bufnr)
            if vim.g.disable_autoformat then
              return
            end
            local timeout_ms = vim.bo[bufnr].filetype == "tex" and 2000 or 500
            return { timeout_ms = timeout_ms, lsp_format = "fallback", stop_after_first = true }
          end
        '';
      };
    };

    lint = lib.mkIf neovim.full {
      enable = true;
      autoInstall.enable = false;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      lintersByFt = {
        c = ["clangtidy"];
        h = ["clangtidy"];
        cpp = ["clangtidy"];
        hpp = ["clangtidy"];
        clojure = ["clj-kondo"];
        java = ["checkstyle"];
        javascript = ["eslint_d"];
        lua = ["luacheck"];
        markdown = ["vale"];
        python = ["ruff" "flake8"];
        tex = ["chktex"];
        text = ["vale"];
      };
      linters.chktex.args = [
        "-v0"
        "-I0"
        "-n3" # Enclose previous parenthesis with {}
        "-s"
        ":"
        "-f"
        "%l%b%c%b%d%b%k%b%n%b%m%b%b%b"
      ];
    };

    trim.enable = true;
    guess-indent = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPre" "BufNewFile"];
      };
    };
  };
}
