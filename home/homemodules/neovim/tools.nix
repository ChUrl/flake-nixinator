{
  lib,
  mylib,
  pkgs,
  neovim,
  ...
}: let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  useZathura = neovim.vimtexPdfViewer == "zathura";
in {
  plugins = {
    vimtex = lib.mkIf neovim.full {
      enable = true;
      # Avoid pulling duplicate texliveMedium / zathura / xdotool closures:
      # texliveFull is provided by homemodules.docs, zathura/sioyek by their
      # respective homemodules, and xdotool by homemodules.packages (Linux only).
      texlivePackage = null;
      zathuraPackage = null;
      xdotoolPackage = null;

      settings =
        {
          mappings_enabled = true;
          view_method =
            if useZathura && isDarwin
            then "zathura_simple"
            else neovim.vimtexPdfViewer;
          syntax_conceal_disable = false;
          syntax_conceal = {
            accents = 1;
            ligatures = 1;
            cites = 1;
            fancy = 1;
            texTabularChar = 1;
            spacing = 1;
            greek = 1;
            math_bounds = 1;
            math_delimiters = 1;
            math_fracs = 1;
            math_super_sub = 1;
            math_symbols = 1;
            sections = 1;
            styles = 1;
          };
          compiler_method = "latexmk";
          compiler_clean_paths = ["_minted*" "svg-inkscape*"];
          compiler_latexmk = {
            options = [
              "-verbose"
              "-file-line-error"
              "-synctex=1"
              "-interaction=nonstopmode"
              "-shell-escape"
            ];
            aux_dir = ".aux";
            out_dir = ".out";
          };
        }
        // lib.optionalAttrs (useZathura && isDarwin) {
          view_zathura_use_synctex = 0;
        };
    };

    markview = lib.mkIf neovim.full {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.ft = ["markdown"];
      };
    };

    typst-preview = lib.mkIf neovim.full {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.ft = ["typst"];
      };
      settings.dependencies_bin = {
        tinymist = "${pkgs.tinymist}/bin/tinymist";
        websocat = "${pkgs.websocat}/bin/websocat";
      };
    };

    opencode = lib.mkIf neovim.full {
      enable = true;
      settings = {
        server = {
          url = "http://localhost:${toString mylib.ports.common.opencodeServer}";
          start = false;
        };
        events.permissions.edits.enabled = false;
      };
    };

    presence = lib.mkIf neovim.full {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = ["BufReadPost" "BufNewFile"];
      };
      settings = {
        auto_update = true;
        show_time = false;
      };
    };
  };

  opts.autoread = lib.mkIf neovim.full true;
}
