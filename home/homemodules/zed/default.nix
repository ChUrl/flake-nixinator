{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  hostname,
  ...
}: let
  inherit (config.homemodules) zed color;
  flakeExpr = "(builtins.getFlake \"${config.paths.nixflake}\")";
  hostCfgExpr =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${flakeExpr}.darwinConfigurations.\"${hostname}\""
    else "${flakeExpr}.nixosConfigurations.\"${hostname}\"";
in {
  options.homemodules.zed = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf zed.enable {
    homemodules.impermanence.directories = [
      ".config/zed"
      ".local/share/zed"
    ];
    programs.zed-editor = {
      enable = true;
      package = pkgs.zed-editor;
      enableMcpIntegration = true;
      mutableUserKeymaps = false;
      mutableUserSettings = false;
      mutableUserTasks = false;
      mutableUserDebug = false;

      extensions = [
        "catppuccin"
        "catppuccin-icons"
        "comment"
        "git-firefly"

        "nix"
        "perl"
        "fish"
        "lua"
        "toml"
        "csharp"
        "java"
        "latex"
        "typst"
        "haskell"
        "glsl"
        "mermaid"
        "clojure"
        "verilog"
        "qml"
        "plantuml"
        "graphviz"

        "dockerfile"
        "docker-compose"

        "html"
        "xml"
        "scss"
        "rainbow-csv"
        "sql"
        "svelte"
        "svelte-mcp"
        "jinja2"

        "just"
        "make"
        "neocmake"
        "assembly"
        "wat"
        "linkerscript"
        "r"
      ] ++ zed.extraExtensions;

      themes = {};
      userDebug = [];

      # TODO: Add neovim keymaps
      userKeymaps = [
        {
          context = "Workspace";
          bindings = {
            "ctrl-/" = "terminal_panel::Toggle";
          };
        }
        {
          context = "Editor";
          unbind = {
            "ctrl-/" = [
              "editor::ToggleComments"
              {
                advance_downwards = false;
              }
            ];
          };
        }
        {
          context = "(vim_mode == normal || vim_mode == visual) && !menu";
          bindings = {
            "ctrl-c" = "editor::ToggleComments";
          };
        }
      ];

      userSettings = lib.recursiveUpdate {
        buffer_font_family = color.font;
        terminal.font_family = color.font;
        theme = "Catppuccin ${color.flavorTitle}";
        icon_theme = "Catppuccin ${color.flavorTitle}";
        ui_font_size = zed.uiFontSize;
        buffer_font_size = zed.fontSize;

        project_panel.dock = "left";
        outline_panel.dock = "left";
        collaboration_panel.dock = "left";
        git_panel = {
          dock = "left";
          tree_view = true;
        };

        # TODO: Doesn't work, although perlnavigator advertises Perl::Tidy autoformatting...
        languages = {
          Perl = {
            formatter = "language_server";
          };
        };

        auto_signature_help = true;
        lsp = {
          nil = {
            initialization_options = {
              formatting = {
                # command = null;
                command = ["${pkgs.alejandra}/bin/alejandra"];
              };
            };
          };
          nixd = {
            initialization_options = {
              nixpkgs.expr = "import ${flakeExpr}.inputs.nixpkgs { }";
              formatting = {
                command = ["${pkgs.alejandra}/bin/alejandra"];
              };
              options = {
                nixos.expr = "${hostCfgExpr}.options";
                home-manager.expr = "${hostCfgExpr}.options.home-manager.users.type.getSubOptions []";
              };
            };
          };
          # No idea how to configure the formatter
          # perlnavigator-server = let
          #   # TODO: Duplicated in neovim/default.nix. Need Perl module.
          #   perl = pkgs.perl.withPackages (p:
          #     with p; [
          #       PLS
          #       PerlCritic
          #       PerlTidy
          #       NetOpenSSH
          #       DateTime
          #       DBI
          #       DBDMariaDB
          #       CursesUI
          #       TextCSV_XS
          #     ]);
          # in {
          #   initialization_options = {
          #     "perlnavigator.perlPath" = "${perl}/bin";
          #     "perlnavigator.includePaths" = ["${perl}/lib/perl5"];
          #   };
          # };
        };

        disable_ai = false;
        agent = {
          dock = "right";
          sidebar_side = "right";
        };
        agent_servers = {
          claude-acp = {
            type = "registry";
          };
          codex-acp = {
            type = "registry";
          };
          gemini = {
            type = "registry";
          };
          mistral-vibe = {
            type = "registry";
          };
          opencode = {
            type = "registry";
          };
        };

        telemetry = {
          diagnostics = false;
          metrics = false;
        };

        vim_mode = true;
        which_key = {
          enabled = true;
          delay_ms = 10;
        };
      } zed.extraSettings;

      userTasks = [];
    };
  };
}
