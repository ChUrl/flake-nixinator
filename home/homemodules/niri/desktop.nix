# Desktop environment integration shared by the Niri session:
# GTK/dconf/Qt/Kvantum/Dolphin theming, cursor, polkit agent, waypaper, dunst, walker.
{
  config,
  nixosConfig,
  lib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) niri color;
  catppuccinTheme = "catppuccin-${color.flavor}-${color.accent}";
  gtkThemeName = "${catppuccinTheme}-standard";
in {
  config = lib.mkIf niri.enable {
    assertions = [
      {
        assertion = builtins.hasAttr "swaylock" nixosConfig.security.pam.services;
        message = "Can't enable swaylock in Niri without security.pam.services.swaylock!";
      }
    ];

    # State of waypaper and the elephant backend of walker (both configured below)
    homemodules.impermanence.directories = [
      ".cache/elephant"
      ".local/state/waypaper"
    ];

    gtk = let
      gtkConfig = {
        enable = true;

        colorScheme =
          if color.isDark
          then "dark"
          else "light";

        iconTheme = {
          package = color.iconPackage;
          name = color.iconTheme;
        };

        cursorTheme = {
          name = color.cursor;
          package = color.cursorPackage;
        };

        theme = {
          name = gtkThemeName;
          package = pkgs.catppuccin-gtk.override {
            variant = color.flavor;
            accents = [color.accent];
            size = "standard";
          };
        };
      };

      gtkExtraConfig = {
        gtk-application-prefer-dark-theme =
          if color.isDark
          then 1
          else 0;
      };
    in
      gtkConfig
      // {
        gtk3 =
          gtkConfig
          // {
            extraConfig = gtkExtraConfig;
          };
        gtk4 =
          gtkConfig
          // {
            extraConfig = gtkExtraConfig;
          };
      };

    dconf = {
      enable = true;
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme =
            if color.isDark
            then "prefer-dark"
            else "prefer-light";
        };
      };
    };

    qt = let
      qtConfig = qtct: {
        Appearance = {
          icon_theme = color.iconTheme;
          standard_dialogs = "xdgdesktopportal";
          style = "kvantum";
          custom_palette = true;
          color_scheme_path = "${config.home.homeDirectory}/.config/${qtct}/colors/${catppuccinTheme}.conf";
        };
        Fonts = {
          fixed = color.font;
          general = nixosConfig.fonts.fontconfig.defaultFonts.sansSerif;
        };
      };
    in {
      enable = true;
      platformTheme.name = "qt6ct";

      kvantum = {
        enable = true;

        themes = with pkgs; [
          (catppuccin-kvantum.override {
            variant = color.flavor;
            accent = color.accent;
          })
        ];

        settings = {
          General.theme = catppuccinTheme;
        };
      };

      qt5ctSettings = qtConfig "qt5ct";
      qt6ctSettings = qtConfig "qt6ct";
    };

    xdg.configFile = {
      "qt5ct/colors/${catppuccinTheme}.conf".source = "${pkgs.catppuccin-qt5ct}/share/qt5ct/colors/${catppuccinTheme}.conf";
      "qt6ct/colors/${catppuccinTheme}.conf".source = "${pkgs.catppuccin-qt5ct}/share/qt5ct/colors/${catppuccinTheme}.conf";
      "dolphinrc".source = (pkgs.formats.ini {}).generate "dolphinrc" {
        General = {
          BrowseThroughArchives = true;
          ConfirmClosingMultipleTabs = false;
          OpenExternallyCalledFolderInNewTab = false;
          RememberOpenedTabs = false;
          ShowSelectionToggle = false;
          ShowToolTips = true;
        };

        CompactMode.PreviewSize = 32;
        ContextMenu.ShowViewMode = false;
        DetailsMode.PreviewSize = 32;
        Icons.Theme = color.iconTheme;
        "KFileDialog Settings"."Places Icons Static Size" = 32;
        MainWindow.MenuBar = "Disabled";
        PlacesPanel.IconSize = 32;
        UiSettings.ColorScheme = "*";
      };
      "kdeglobals".source = (pkgs.formats.ini {}).generate "kdeglobals" {
        KDE.ShowDeleteCommand = true;
        PreviewSettings.EnableRemoteFolderThumbnail = true;
      };
      "kservicemenurc".source = (pkgs.formats.ini {}).generate "kservicemenurc" {
        Show = {
          forgetfileitemaction = true;
          hidefileitemaction = false;
          kactivitymanagerd_fileitem_linking_plugin = false;
          makefileactions = true;
          mountisoaction = true;
          movetonewfolderaitemaction = false;
          nextclouddolphinactionplugin = true;
          setfoldericonitemaction = false;
          tagsfileitemaction = false;
        };
      };
    };

    # Disable Niri's kde auth agent and start gnome auth agent instead
    systemd.user.services.niri-flake-polkit = lib.mkForce {};

    systemd.user.services.polkit-gnome-authentication-agent-1 = {
      Unit = {
        Description = "polkit-gnome-authentication-agent-1";
        Wants = ["graphical-session.target"];
        After = ["graphical-session.target"];
      };
      Install = {
        WantedBy = ["graphical-session.target"];
      };
      Service = {
        Type = "simple";
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };

    systemd.user.services.niriusd = {
      Unit = {
        Description = "Nirius daemon for Niri";
        PartOf = ["graphical-session.target"];
        After = ["graphical-session.target"];
      };
      Install = {
        WantedBy = ["graphical-session.target"];
      };
      Service = {
        Type = "simple";
        ExecStart = "${pkgs.nirius}/bin/niriusd";
        Restart = "on-failure";
        RestartSec = 1;
      };
    };

    home = {
      file = {
        # Link theme for flatpak
        ".themes/${config.gtk.theme.name}".source = "${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}";

        ".config/waypaper/config.ini".text = lib.generators.toINI {} {
          Settings = {
            use_xdg_state = true;
            language = "en";
            show_path_in_tooltip = true;
            fill = "fill";
            sort = "name";
            color = "#ffffff";
            subfolders = false;
            all_subfolders = false;
            show_hidden = false;
            show_gifs_only = false;
            zen_mode = false;
            number_of_columns = 3;
            swww_transition_type = "wipe";
            swww_transition_step = 90;
            swww_transition_angle = 30;
            swww_transition_duration = 1;
            swww_transition_fps = 60;
            mpvpaper_sound = false;
          };
        };
      };

      sessionVariables = {
        GDK_BACKEND = "wayland";
      };

      pointerCursor = {
        enable = true;
        gtk.enable = true;
        x11.enable = true;
        package = color.cursorPackage;
        name = color.cursor;
        size = color.cursorSize;
      };

      packages = with pkgs; [
        xwayland-satellite
        nirius
        wiremix # Audio control
        awww
        waypaper
        wtype # For elephant

        # GTK
        nautilus # Fallback file chooser used by xdg-desktop-portal-gnome
        sassc
        gnome-themes-extra

        # Qt
        libsForQt5.qtstyleplugin-kvantum
        kdePackages.qtstyleplugin-kvantum
        libsForQt5.qt5ct
        kdePackages.qt6ct
        kdePackages.ark
        kdePackages.dolphin
        kdePackages.dolphin-plugins
        kdePackages.qtsvg
        kdePackages.kio
        kdePackages.kio-fuse
        kdePackages.kio-extras

        # In case we fallback to the default niri config/keybindings
        alacritty
        fuzzel
      ];
    };

    services.wlsunset = {
      enable = true;
      sunset = "22:00";
      sunrise = "07:00";
      duration = 1800; # 30-minute smooth fade
      temperature = {
        day = 6500;
        night = 4000;
      };
    };

    services.swayidle = let
      lockCmd = "${pkgs.procps}/bin/pidof swaylock || ${lib.getExe pkgs.swaylock-effects} -f";
    in {
      enable = true;
      systemdTargets = ["graphical-session.target"];
      events = {
        lock = lockCmd;
        before-sleep = lockCmd;
      };
    };

    programs.swaylock = {
      enable = true;
      package = pkgs.swaylock-effects;
      settings = {
        screenshots = true;
        clock = true;
        timestr = "%H:%M";
        datestr = "%a, %d %b";
        indicator = true;
        indicator-radius = 110;
        indicator-thickness = 8;
        indicator-caps-lock = true;
        ignore-empty-password = true;
        show-failed-attempts = true;
        effect-blur = "7x5";
        effect-vignette = "0.5:0.5";
        fade-in = 0.2;
        font = color.font;

        color = color.hex.base;
        bs-hl-color = color.hex.rosewater;
        caps-lock-bs-hl-color = color.hex.rosewater;
        caps-lock-key-hl-color = color.hex.green;
        inside-color = "${color.hex.base}cc";
        inside-clear-color = "${color.hex.base}cc";
        inside-caps-lock-color = "${color.hex.base}cc";
        inside-ver-color = "${color.hex.base}cc";
        inside-wrong-color = "${color.hex.base}cc";
        key-hl-color = color.hex.green;
        layout-bg-color = "00000000";
        layout-border-color = "00000000";
        layout-text-color = color.hex.text;
        line-color = "00000000";
        line-clear-color = "00000000";
        line-caps-lock-color = "00000000";
        line-ver-color = "00000000";
        line-wrong-color = "00000000";
        ring-color = color.hex.accent;
        ring-clear-color = color.hex.rosewater;
        ring-caps-lock-color = color.hex.peach;
        ring-ver-color = color.hex.blue;
        ring-wrong-color = color.hex.red;
        separator-color = "00000000";
        text-color = color.hex.text;
        text-clear-color = color.hex.rosewater;
        text-caps-lock-color = color.hex.peach;
        text-ver-color = color.hex.blue;
        text-wrong-color = color.hex.red;
      };
    };

    services.dunst = {
      enable = true;

      iconTheme.package = color.iconPackage;
      iconTheme.name = color.iconTheme;

      settings = {
        global = {
          follow = "keyboard";
          font = "${color.font} 11";
          offset = "9x11";
          background = color.hexS.base;
          foreground = color.hexS.text;
          frame_width = 2;
          corner_radius = 8;
          separator_color = "frame";
        };

        urgency_low = {
          frame_color = color.hexS.green;
        };

        urgency_normal = {
          frame_color = color.hexS.green;
        };

        urgency_critical = {
          frame_color = color.hexS.red;
        };
      };
    };

    programs.walker = {
      enable = true;
      package = pkgs.walker; # NOTE: The flake package was broken on 2026-08-31
      runAsService = true;

      # https://github.com/abenz1267/walker/blob/master/resources/config.toml
      config = {
        theme = color.scheme;

        providers = {
          default = ["desktopapplications"];
        };
        empty = ["desktopapplications"];

        selection_wrap = true;
        hide_quick_activation = true;
        actions_as_menu = true;
      };

      themes.${color.scheme} = let
        border-radius = "8px";
      in {
        style = ''
          @define-color rosewater #${color.hex.rosewater};
          @define-color flamingo #${color.hex.flamingo};
          @define-color pink #${color.hex.pink};
          @define-color mauve #${color.hex.mauve};
          @define-color red #${color.hex.red};
          @define-color maroon #${color.hex.maroon};
          @define-color peach #${color.hex.peach};
          @define-color yellow #${color.hex.yellow};
          @define-color green #${color.hex.green};
          @define-color teal #${color.hex.teal};
          @define-color sky #${color.hex.sky};
          @define-color sapphire #${color.hex.sapphire};
          @define-color blue #${color.hex.blue};
          @define-color lavender #${color.hex.lavender};
          @define-color text #${color.hex.text};
          @define-color subtext1 #${color.hex.subtext1};
          @define-color subtext0 #${color.hex.subtext0};
          @define-color overlay2 #${color.hex.overlay2};
          @define-color overlay1 #${color.hex.overlay1};
          @define-color overlay0 #${color.hex.overlay0};
          @define-color surface2 #${color.hex.surface2};
          @define-color surface1 #${color.hex.surface1};
          @define-color surface0 #${color.hex.surface0};
          @define-color base #${color.hex.base};
          @define-color mantle #${color.hex.mantle};
          @define-color crust #${color.hex.crust};

          @define-color accent #${color.hex.accent};

          * {
            all: unset;
            font-family: ${color.font};
          }

          .normal-icons {
            -gtk-icon-size: 16px;
          }

          .large-icons {
            -gtk-icon-size: 32px;
          }

          scrollbar {
            opacity: 0;
          }

          .box-wrapper {
            box-shadow:
              0 19px 38px rgba(0, 0, 0, 0.3),
              0 15px 12px rgba(0, 0, 0, 0.22);
            background: @base;
            padding: 20px;
            border-radius: ${border-radius};
            border: 2px solid @accent;
          }

          .preview-box,
          .elephant-hint,
          .placeholder {
            color: @text;
          }

          .search-container {
            border-radius: ${border-radius};
            background: @mantle;
            padding: 8px;
          }

          .input placeholder {
            opacity: 0.5;
          }

          .input selection {
            background: @surface1;
          }

          .input {
            caret-color: @text;
            background: none;
            padding: 10px;
            color: @text;
          }

          .list {
            color: @text;
          }

          .item-box {
            border-radius: ${border-radius};
            padding: 10px;
          }

          .item-quick-activation {
            background: alpha(@mauve, 0.25);
            border-radius: ${border-radius};
            padding: 10px;
          }

          child:selected .item-box,
          row:selected .item-box {
            background: alpha(@surface0, 0.6);
          }

          .item-subtext {
            font-size: 12px;
            opacity: 0.5;
          }

          .providerlist .item-subtext {
            font-size: unset;
            opacity: 0.75;
          }

          .item-image-text {
            font-size: 28px;
          }

          .preview {
            border: 1px solid alpha(@mauve, 0.25);
            border-radius: ${border-radius};
            color: @text;
          }

          .calc .item-text {
            font-size: 24px;
          }

          .symbols .item-image {
            font-size: 24px;
          }

          .todo.done .item-text-box {
            opacity: 0.25;
          }

          .todo.urgent {
            font-size: 24px;
          }

          .todo.active {
            font-weight: bold;
          }

          .bluetooth.disconnected {
            opacity: 0.5;
          }

          .preview .large-icons {
            -gtk-icon-size: 64px;
          }

          .keybinds {
            padding-top: 10px;
            border-top: 1px solid @surface0;
            font-size: 12px;
            color: @text;
          }

          .keybind-button {
            opacity: 0.5;
          }

          .keybind-button:hover {
            opacity: 0.75;
          }

          .keybind-bind {
            text-transform: lowercase;
            opacity: 0.35;
          }

          .keybind-label {
            padding: 2px 4px;
            border-radius: ${border-radius};
            border: 1px solid @text;
          }

          .error {
            padding: 10px;
            background: @red;
            color: @base;
          }

          :not(.calc).current {
            font-style: italic;
          }

          .preview-content.archlinuxpkgs,
          .preview-content.dnfpackages {
            font-family: monospace;
          }
        '';
      };
    };
  };
}
