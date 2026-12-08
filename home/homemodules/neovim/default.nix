{
  inputs,
  system,
  headless,
  username,
  hostname,
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) neovim color;
  nixvimArgs = {
    inherit config lib mylib pkgs neovim color hostname username;
  };
in {
  options.homemodules.neovim = import ./options.nix {inherit lib mylib headless;};

  config = lib.mkIf neovim.enable {
    homemodules.impermanence.directories = [
      ".cache/nvim"
      ".cache/vimtex"
      ".local/share/nvim"
      ".local/state/nvim"
      ".vim/undo"
    ];

    home = {
      file.".config/neovide/config.toml".source = ./neovide_config.ini;
      file.".config/vale/.vale.ini".source = ./vale_config.ini;

      sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };

      packages = with pkgs;
        builtins.concatLists [
          (lib.optionals neovim.neovide [neovide])

          # Always-on minimal dependencies (all hosts, including headless/VPS)
          [
            (ripgrep.override {withPCRE2 = true;})
            lua54Packages.jsregexp # For tree-sitter / LuaSnip
            nixd
            alejandra # nix formatter
          ]

          # Full IDE toolchains, linters, formatters & extra LSP tools
          # (LSP servers managed by programs.nixvim.lsp.servers are installed by NixVim directly)
          (lib.optionals neovim.full [
            # Extra language servers / tools not auto-installed by NixVim
            nil
            pyrefly
            ty
            typescript

            # Linters
            checkstyle # java
            clippy # rust
            clj-kondo # clojure
            eslint_d # javascript
            lua54Packages.luacheck
            vale # text

            # Formatters
            air-formatter
            cljfmt
            google-java-format
            html-tidy
            jq # json
            just-formatter
            mbake
            rustfmt
            stylua
            tombi
            typstyle

            nodejs_latest
            uv

            (perl.withPackages (p:
              with p; [
                PLS
                PerlCritic
                PerlTidy
                NetOpenSSH
                DateTime
                DBI
                DBDMariaDB
                CursesUI
                TextCSV_XS
              ]))

            (python314.withPackages (p:
              with p; [
                # Linters & formatters
                ruff
                flake8
                pylint
                black

                numpy
                matplotlib
                requests
                pygments
                pyyaml
              ]))

            (rWrapper.override {
              packages = with rPackages; [
                languageserver
                ggplot2
                ggnewscale
                ggh4x
                ggalluvial
                plotly
                shiny
                readr
                tibble
                svglite
                dplyr
                tidyr
                scales
                patchwork
              ];
            })
          ])
        ];
    };

    programs.nixvim = {
      # Use the host's package set instead of letting nixvim import its own
      # (also silences the "follows affected nixpkgs.source" warning and makes
      # CPU-tuned hosts build nvim with their tuned stdenv).
      nixpkgs.pkgs = pkgs;

      defaultEditor = true;
      enable = true;
      enableMan = false;
      luaLoader.enable = true;
      viAlias = neovim.alias;
      vimAlias = neovim.alias;

      # Avoid installing duplicate ripgrep alongside our PCRE2-enabled one
      dependencies.ripgrep.package = pkgs.ripgrep.override {withPCRE2 = true;};

      performance.byteCompileLua = {
        enable = true;
        configs = true;
        initLua = true;
        nvimRuntime = true;
        plugins = true;
      };

      imports = [
        (import ./settings.nix nixvimArgs)
        (import ./keymaps.nix nixvimArgs)
        (import ./lsp.nix nixvimArgs)
        (import ./completion.nix nixvimArgs)
        (import ./formatting-linting.nix nixvimArgs)
        (import ./treesitter.nix nixvimArgs)
        (import ./ui.nix nixvimArgs)
        (import ./navigation.nix nixvimArgs)
        (import ./git.nix nixvimArgs)
        (import ./tools.nix nixvimArgs)
        (import ./extra-plugins.nix nixvimArgs)
      ];
    };
  };
}
