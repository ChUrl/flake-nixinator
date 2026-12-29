{
  config,
  lib,
  pkgs,
  neovim,
  hostname,
  ...
}: let
  flakeExpr = "(builtins.getFlake \"${config.paths.nixflake}\")";
  hostCfgExpr =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${flakeExpr}.darwinConfigurations.\"${hostname}\""
    else "${flakeExpr}.nixosConfigurations.\"${hostname}\"";
in {
  plugins = {
    lspconfig.enable = true;

    lazydev = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.ft = ["lua"];
      };
    };

    clangd-extensions = lib.mkIf neovim.full {
      enable = true;
      settings.inlay_hints.inline = false;
    };

    haskell-tools = lib.mkIf neovim.full {
      enable = true;
      hlsPackage = pkgs.haskell-language-server;
    };

    rustaceanvim = lib.mkIf neovim.full {
      enable = true;
      settings = {
        tools = {
          enable_clippy = true;
          float_win_config.border = "rounded";
        };
        server.default_settings."rust-analyzer" = {
          cargo.allFeatures = true;
          checkOnSave = {
            allFeatures = true;
            allTargets = true;
            command = "clippy";
            extraArgs = [
              "--"
              "--no-deps"
              "-Dclippy::pedantic"
              "-Dclippy::nursery"
              "-Dclippy::unwrap_used"
              "-Dclippy::enum_glob_use"
              "-Dclippy::complexity"
              "-Dclippy::perf"
            ];
          };
        };
      };
    };

    jdtls = lib.mkIf neovim.full {
      enable = true;
      jdtLanguageServerPackage = pkgs.jdt-language-server;
      settings = {
        cmd = [
          "jdtls"
          "-data"
          {
            __raw = ''
              vim.fn.stdpath("data") .. "/eclipse/" .. vim.fn.fnamemodify(
                vim.fs.dirname(vim.fs.find({ "gradlew", ".git", "mvnw" }, { upward = true })[1] or vim.fn.getcwd()),
                ":p:h:t"
              )
            '';
          }
        ];
        root_dir.__raw = ''
          vim.fs.dirname(vim.fs.find({ "gradlew", ".git", "mvnw" }, { upward = true })[1])
        '';
      };
    };
  };

  lsp = {
    onAttach = ''
      -- Svelte LSP workaround: notify server on JS/TS writes
      if client.name == "svelte" then
        vim.api.nvim_create_autocmd("BufWritePost", {
          pattern = { "*.js", "*.ts" },
          group = vim.api.nvim_create_augroup("svelte_ondidchangetsorjsfile", { clear = true }),
          callback = function(ctx)
            client:notify("$/onDidChangeTsOrJsFile", { uri = ctx.match })
          end,
        })
      end
    '';

    servers =
      {
        # Global LSP capabilities shared by all servers (blink.cmp + native LSP folding)
        "*".config.capabilities.__raw = ''
          (function()
            local caps = vim.lsp.protocol.make_client_capabilities()
            caps.textDocument.foldingRange = {
              dynamicRegistration = false,
              lineFoldingOnly = true,
            }
            local ok, blink = pcall(require, "blink.cmp")
            if ok then
              caps = blink.get_lsp_capabilities(caps)
            end
            return caps
          end)()
        '';

        # Always enabled on every host so editing Nix configs gets full flake option discovery
        nixd = {
          enable = true;
          config = {
            cmd = [
              "nixd"
              "--inlay-hints=true"
              "--semantic-tokens=true"
            ];
            settings.nixd = {
              nixpkgs.expr = "import ${flakeExpr}.inputs.nixpkgs { }";
              formatting.command = ["alejandra"];
              options = {
                nixos.expr = "${hostCfgExpr}.options";
                home-manager.expr = "${hostCfgExpr}.options.home-manager.users.type.getSubOptions []";
              };
            };
          };
        };
      }
      // lib.optionalAttrs neovim.full {
        autotools_ls.enable = true;
        basedpyright.enable = true;
        clangd = {
          enable = true;
          config = {
            cmd = [
              "clangd"
              "--all-scopes-completion"
              "--background-index"
              "--clang-tidy"
              "--completion-style=detailed"
              "--fallback-style=llvm"
              "--function-arg-placeholders=0"
              "--header-insertion=iwyu"
              "--header-insertion-decorators"
              "--pch-storage=memory"
            ];
            capabilities.offsetEncoding = ["utf-16"];
            init_options = {
              usePlaceholders = true;
              completeUnimported = true;
              clangdFileStatus = true;
            };
          };
        };
        clojure_lsp.enable = true;
        cmake.enable = true;
        cssls.enable = true;
        html.enable = true;
        just.enable = true;
        lua_ls.enable = true;
        ols.enable = true;
        perlpls = {
          enable = true;
          package = null; # Provided by custom perl.withPackages in home.packages
        };
        perlnavigator.enable = true;
        qmlls = {
          enable = true;
          package = null; # Provided by project devshells; avoids pulling qt6.qtdeclarative globally
          config.cmd = [
            "qmlls"
            "-E" # Use QML_IMPORT_PATH env variable
          ];
        };
        r_language_server.enable = true; # Provided by custom rWrapper in home.packages
        svelte.enable = true;
        tailwindcss.enable = true;
        texlab = {
          enable = true;
          config.settings.texlab = {
            # Match VimTeX's latexmk aux_dir/out_dir (tools.nix) so texlab can read
            # .aux/.log files. Keep useFileList disabled: texlab 5.26 parses binary
            # .pdf/image/font entries from .fls as TeX source and emits NUL-byte
            # completions that crash strdisplaywidth (E976) in colorful-menu.
            build = {
              auxDirectory = ".aux";
              logDirectory = ".aux";
              pdfDirectory = ".out";
              useFileList = false;
              onSave = false;
              forwardSearchAfter = false;
            };
            # nvim-lint already runs chktex on tex buffers
            chktex = {
              onOpenAndSave = false;
              onEdit = false;
            };
            latexFormatter = "latexindent";
            latexindent = {
              modifyLineBreaks = true;
            };
            bibtexFormatter = "texlab";
          };
        };
        tinymist = {
          enable = true;
          config.settings = {
            formatterMode = "typstyle";
            exportPdf = "onType";
            semanticTokens = "disable";
          };
        };
        vtsls = {
          enable = true;
          config.settings = {
            vtsls.autoUseWorkspaceTsdk = true;
            typescript.suggest.completeFunctionCalls = true;
            javascript.suggest.completeFunctionCalls = true;
          };
        };
      };
  };
}
