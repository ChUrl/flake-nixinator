{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) sioyek color;

  uiFontSize = 15;

  # Apply the UI font across all Qt widgets (status bar, TOC, command palette)
  # since Sioyek's ui_font/status_font don't propagate consistently to all Qt
  # views, and hide Qt scrollbars.
  sioyekStylesheet = pkgs.writeText "sioyek.qss" ''
    * {
      font-family: "${color.font}";
      font-size: ${toString uiFontSize}px;
    }
    QScrollBar:vertical { width: 0px; }
    QScrollBar:horizontal { height: 0px; }
  '';

  # Wrap sioyek to apply the Qt stylesheet and, on Linux, force XWayland
  # (xwayland-satellite under niri) because Qt 6's QOpenGLWidget fails to create
  # an EGL context under Wayland on NVIDIA (QEGLPlatformContext: error 3009).
  sioyekWrapped = pkgs.symlinkJoin {
    name = "sioyek-wrapped-${pkgs.sioyek.version}";
    paths = [pkgs.sioyek];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/sioyek \
        --add-flags "-stylesheet ${sioyekStylesheet}" \
        ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux "--set QT_QPA_PLATFORM xcb"}
    '';
  };

  # Sioyek color_3 / color_4 options expect space-separated RGB(A) floats in [0, 1].
  rgb = name:
    lib.concatMapStringsSep " " (c: toString (c / 255.0)) color.rgb.${name};
  rgba = name: alpha: "${rgb name} ${toString alpha}";
in {
  options.homemodules.sioyek = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf sioyek.enable {
    homemodules.impermanence.directories = [".local/share/sioyek"];

    programs.sioyek = {
      enable = true;
      package = sioyekWrapped;

      bindings = {
        goto_toc = "<tab>";
        fit_to_page_height = "a";
        fit_to_page_width = "s";
        toggle_two_page_mode = "d";
        toggleconfig_recto_verso_adjustment = "D";
        synctex_under_cursor = "S";

        "next_page;goto_top_of_page" = "J";
        "previous_page;goto_top_of_page" = "K";
        screen_down = "<C-d>";
        screen_up = "<C-u>";
        prev_state = "<C-o>";
        next_state = "<C-i>";
      };

      config = {
        # Fonts (sioyek uses pixel sizes; 15px ≈ 11pt in zathura)
        ui_font = color.font;
        status_font = color.font;
        font_size = toString uiFontSize;
        status_bar_font_size = toString uiFontSize;

        # Statusbar & behavior (mirrors zathura guioptions, statusbar-basename, recolor-keephue)
        menu_screen_width_ratio = "1.0";
        show_document_name_in_statusbar = "1";
        show_doc_path = "0";
        preserve_image_colors_in_dark_mode = "1";
        recto_verso_adjustment = "1";
        check_for_updates_on_startup = "0";
        should_warn_about_user_key_override = "0";

        # Colorscheme
        background_color = rgb "base";
        dark_mode_background_color = rgb "base";
        custom_background_color = rgb "base";
        custom_text_color = rgb "text";
        custom_color_mode_empty_background_color = rgb "base";
        page_separator_width = "2";
        page_separator_color = rgb "surface0";

        status_bar_color = rgb "accent";
        status_bar_text_color = rgb "accentText";

        ui_background_color = rgb "base";
        ui_text_color = rgb "text";
        ui_selected_background_color = rgb "accent";
        ui_selected_text_color = rgb "accentText";

        text_highlight_color = rgb "accent";
        search_highlight_color = rgb "accentHl";
        unselected_search_highlight_color = rgb "accent";
        synctex_highlight_color = rgb "accentHl";
        link_highlight_color = rgb "accentDim";
        visual_mark_color = rgba "accent" 0.2;
      };
    };
  };
}
