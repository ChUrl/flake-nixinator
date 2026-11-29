{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) sioyek color;

  # Qt 6's QOpenGLWidget fails to create an EGL context under Wayland on NVIDIA
  # (QEGLPlatformContext: Failed to create context: 3009), leaving sioyek
  # running invisibly without mapping a window. Force XWayland (xwayland-satellite
  # under niri) so OpenGL uses GLX instead.
  sioyek-xcb = pkgs.symlinkJoin {
    name = "sioyek-xcb-${pkgs.sioyek.version}";
    paths = [pkgs.sioyek];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/sioyek --set QT_QPA_PLATFORM xcb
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
      package =
        if pkgs.stdenv.hostPlatform.isLinux
        then sioyek-xcb
        else pkgs.sioyek;

      config = {
        # Fonts (mirrors zathura font = "${color.font} 11")
        ui_font = color.font;
        status_font = color.font;
        font_size = "11";
        status_bar_font_size = "11";

        # Statusbar & behavior (mirrors zathura guioptions, statusbar-basename, recolor-keephue)
        show_document_name_in_statusbar = "1";
        show_doc_path = "0";
        preserve_image_colors_in_dark_mode = "1";
        check_for_updates_on_startup = "0";

        # Colorscheme
        background_color = rgb "base";
        dark_mode_background_color = rgb "base";
        custom_background_color = rgb "base";
        custom_text_color = rgb "text";
        custom_color_mode_empty_background_color = rgb "base";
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
