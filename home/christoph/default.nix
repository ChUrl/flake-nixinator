# This is your home-manager configuration file
# Use this to configure your home environment (it replaces ~/.config/nixpkgs/home.nix)
# The nixosConfig allows to access the toplevel system configuration from within home manager
# https://github.com/nix-community/home-manager/blob/586ac1fd58d2de10b926ce3d544b3179891e58cb/nixos/default.nix#L19
{
  inputs,
  hostname,
  username,
  publicKeys,
  lib,
  mylib,
  nixosConfig,
  config,
  pkgs,
  headless,
  ...
}: let
  inherit (config.homemodules) color;
in
  # This is a HM module.
  # Because no imports/options/config is defined explicitly, everything is treated as config:
  # { inputs, lib, ... }: { ... } gets turned into { inputs, lib, ... }: { config = { ... }; } implicitly.
  {
    # Every module is a nix expression, specifically a function { inputs, lib, ... }: { ... }.
    # Every module (/function) is called with the same arguments as this module.
    # Arguments with matching names are "plugged in" into the right slots,
    # the case of different arity is handled by always providing ellipses (...) in module definitions.

    # Enable and configure my custom HM modules.
    paths = {
      nixflake = lib.mkDefault "${config.home.homeDirectory}/NixFlake";
      dotfiles = lib.mkDefault "${config.paths.nixflake}/config";
    };

    homemodules = {
      # Needed for ~/.ssh/id_ed25519 below (installed by the system sops module)
      sops.secrets =
        lib.optionals
        (nixosConfig.systemmodules.sops-nix.enable && nixosConfig.systemmodules.sops-nix.useSharedSecrets)
        ["ssh-private-key"];

      # Flatpak apps (services.flatpak below), the gc roots nix-flatpak stores
      # in the home directory and the other user state this file configures
      impermanence.directories = [
        ".keychain" # programs.keychain
        ".local/share/flatpak"
        ".local/state/home-manager/gc-roots"
        ".var/app"
        ".zotero" # Flatpak org.zotero.Zotero
      ];

      beets.enable = lib.mkDefault (!headless);
      cava.enable = lib.mkDefault (!headless);

      chromium = {
        enable = lib.mkDefault (!headless);
        google = lib.mkDefault false;
      };

      color = {
        installPackages = lib.mkDefault (!headless);
        extraPackages = with pkgs; [
          papirus-icon-theme
          bibata-cursors
          # Lol
          # inputs.waifu-cursors.packages.${pkgs.stdenv.hostPlatform.system}.all
        ];

        cursor = "Bibata-Modern-Classic";
        cursorSize = 24;
        cursorPackage = pkgs.bibata-cursors;

        iconTheme = "Papirus-Dark";
        iconPackage = pkgs.papirus-icon-theme;

        scheme = "catppuccin-mocha";
        accent = "mauve";
        accentHl = "pink";
        accentDim = "lavender";
        accentText = "base";

        wallpaper = "Windows";
        font = builtins.head nixosConfig.fonts.fontconfig.defaultFonts.monospace;
      };

      docs.enable = lib.mkDefault (!headless);

      firefox = {
        enable = lib.mkDefault (!headless);
        wayland = true;
        vaapi = true;
        textfox = true;
        disableTabBar = true;
      };

      mpd.enable = lib.mkDefault (!headless);
      niri.enable = lib.mkDefault nixosConfig.programs.niri.enable;
      packages.enable = lib.mkDefault true;
      qutebrowser.enable = lib.mkDefault (!headless);
      rmpc.enable = lib.mkDefault (!headless);
      sioyek.enable = lib.mkDefault (!headless);
      terminal.enable = lib.mkDefault true;
      waybar.enable = lib.mkDefault (!headless);
      zathura.enable = lib.mkDefault (!headless);
    };

    manual = {
      manpages.enable = nixosConfig.documentation.enable;
      html.enable = false;
    };

    # Make fonts installed through user packages available to applications.
    # Also updates the font-cache.
    fonts.fontconfig.enable = lib.mkDefault (!headless);

    # This only works when HM is installed as a system module,
    # as nixosConfig won't be available otherwise.
    xdg = {
      enable = true; # This only does xdg path management
      mime.enable = nixosConfig.systemmodules.mime.enable;

      mimeApps = {
        enable = nixosConfig.systemmodules.mime.enable;

        associations.added = nixosConfig.xdg.mime.addedAssociations;
        associations.removed = nixosConfig.xdg.mime.removedAssociations;
        defaultApplications = nixosConfig.xdg.mime.defaultApplications;
      };

      portal = {
        inherit (nixosConfig.xdg.portal) enable xdgOpenUsePortal config extraPortals;
      };
    };

    home = {
      inherit username; # Inherited from flake.nix

      homeDirectory = "/home/${config.home.username}";
      enableNixpkgsReleaseCheck = true;

      # Environment variables
      sessionVariables = lib.mkMerge [
        {
          LANG = "en_US.UTF-8";
          MANPAGER = "nvim +Man!";
        }
        (lib.mkIf (!headless) {
          # TERMINAL = "alacritty -o font.size=12";
          TERMINAL = "kitty";
          BROWSER = "firefox";

          # Enable wayland
          XDG_SESSION_TYPE = "wayland";
          # QT_QPA_PLATFORM = "wayland;xcb";
          QT_QPA_PLATFORM = "wayland";
          NIXOS_OZONE_WL = "1";
          # ELECTRON_OZONE_PLATFORM_HINT = "auto";
          SDL_VIDEODRIVER = "wayland"; # Leave unset as gamescope uses xwayland

          # Run SSH_ASKPASS as GUI, not TTY for Obsidian git
          SSH_ASKPASS_REQUIRE = "prefer";

          # GTK_IM_MODULE, QT_IM_MODULE, XMODIFIERS are set by HomeManager fcitx5 module
        })
      ];

      # Files to generate in the home directory are specified here.
      file = lib.mkMerge [
        {
          ".secrets/age/age.pub".text = "${publicKeys.${username}.age}";

          # The sops config specifies what happens when we call sops edit
          ".sops.yaml".text = ''
            keys:
              - &${username} ${publicKeys.${username}.age}
            creation_rules:
              - path_regex: secrets.yaml$
                key_groups:
                  - age:
                    - *${username}
          '';
        }
        (lib.mkIf (nixosConfig.systemmodules.sops-nix.enable && nixosConfig.systemmodules.sops-nix.useSharedSecrets) {
          # Because we can't access the absolute path /run/secrets/... we have to symlink.
          # This will create a chain of links leading to /run/secrets/... without /nix/store
          # containing the secret contents.
          ".ssh/id_ed25519".source =
            config.lib.file.mkOutOfStoreSymlink
            nixosConfig.sops.secrets.ssh-private-key.path;

          ".ssh/id_ed25519.pub".text = "${publicKeys.${username}.ssh}";

          ".config/nix/nix.conf".source =
            config.lib.file.mkOutOfStoreSymlink
            nixosConfig.sops.templates."nix.conf".path;
        })
        (lib.mkIf nixosConfig.systemmodules.desktopportal.termfilechooser.enable {
          ".config/xdg-desktop-portal-termfilechooser/config".text = ''
            [filechooser]
            cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
            default_dir=$HOME
            env=TERMCMD=kitty --class=file_chooser
            open_mode = suggested
            save_mode = last
          '';
        })
        (lib.mkIf config.homemodules.git.enable {
          ".ssh/allowed_signers".text = "* ${publicKeys.${username}.ssh}";
        })
        (lib.mkIf config.programs.navi.enable {
          ".local/share/navi/cheats/christoph.cheat".source = config.lib.file.mkOutOfStoreSymlink "${config.paths.dotfiles}/navi/christoph.cheat";
        })
        (lib.mkIf (!headless) {
          # killswitch: 0, 1, 2 (off, on, advanced - still on after reboot)
          # netshield: 0, 1, 2 (off, malware, ads+malware+trackers)
          ".config/Proton/VPN/settings.json".text = ''
            {
                "protocol": "wireguard",
                "killswitch": 1,
                "custom_dns": {
                    "enabled": false,
                    "ip_list": []
                },
                "ipv6": true,
                "anonymous_crash_reports": false,
                "features": {
                    "netshield": 1,
                    "moderate_nat": true,
                    "vpn_accelerator": true,
                    "port_forwarding": false
                }
            }
          '';
          ".config/Proton/VPN/app-config.json".text = ''
            {
                "tray_pinned_servers": [
                    "DE",
                    "CH",
                    "AU"
                ],
                "connect_at_app_startup": null,
                "start_app_minimized": true
            }
          '';

          # KeePassXC
          ".config/QtProject.conf".text = ''
            [FileDialog]
            history=@Invalid()
            lastVisited=file://${config.home.homeDirectory}/Documents/KeePass
            qtVersion=5.15.18
            viewMode=Detail
          '';
        })
      ];

      # Here, custom scripts can be run when activating a HM generation.
      # If those scripts contain side-effects, like creating files,
      # they must be placed after the "writeBoundary" node in the execution graph.
      activation = {
        # Example with side-effects:
        # linkObsidianLatexSnippets =
        #   lib.hm.dag.entryAfter ["writeBoundary"]
        #   (mylib.modules.mkLink "~/NixFlake/config/obsidian/latex_snippets.json" "~/Notes/Obsidian/Chriphost/latex_snippets.json");
      };

      # Add stuff for your user as you see fit:
      # packages = with pkgs; []; # Configured in homemodules/packages
    };

    # home.file.".options-doc".source = "${pkgs.modules-options-doc}";

    # Packages with extra options managed by HomeManager natively
    programs = {
      imv = {
        enable = !headless;
        settings = {
          options = {
            background = "${color.hex.base}";
            overlay = true;
            overlay_font = "${color.font}:12";
            overlay_background_color = "${color.hex.accent}";
            overlay_text_color = "${color.hex.accentText}";
          };
        };
      };

      keychain = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
        enableXsessionIntegration = !headless;
        keys = ["id_ed25519" "id_rsa"];
        extraFlags = ["--ignore-missing"];
      };

      mpv = {
        enable = !headless;
        config = {
          gpu-context = "wayland";
          # loop-file = "inf";
          loop-playlist = "inf";
        };
      };

      nix-index = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };

      nushell.enable = false;

      # spicetify = let
      #   spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      # in {
      #   enable = true;
      #
      #   # https://github.com/catppuccin/spicetify
      #   theme = spicePkgs.themes.catppuccin;
      #   colorScheme = "mocha";
      #
      #   wayland = true;
      #
      #   enabledExtensions = with spicePkgs.extensions; [
      #     adblock
      #     hidePodcasts
      #     oneko # cat
      #   ];
      #   # enabledCustomApps = with spicePkgs.apps; [];
      #   enabledSnippets = with spicePkgs.snippets; [
      #     rotatingCoverart
      #     pointer
      #   ];
      # };
    };

    services = {
      kdeconnect = {
        enable = nixosConfig.programs.kdeconnect.enable; # Only the system package sets up the firewall
        indicator = nixosConfig.programs.kdeconnect.enable;
      };

      flatpak = lib.mkIf nixosConfig.services.flatpak.enable {
        # FlatHub stable is only added by default if no custom remotes are specified
        remotes = lib.mkOptionDefault [
          {
            name = "flathub";
            location = "https://flathub.org/repo/flathub.flatpakrepo";
          }
          {
            name = "flathub-beta";
            location = "https://flathub.org/beta-repo/flathub-beta.flatpakrepo";
          }
        ];

        packages = lib.mkMerge [
          []
          (lib.mkIf (!headless) [
            "com.github.tchx84.Flatseal"

            "org.zotero.Zotero"

            # "com.spotify.Client" # Don't need this when spicetify is enabled

            "com.discordapp.Discord"
            # "com.discordapp.DiscordCanary"

            # "com.google.Chrome"
            # "md.obsidian.Obsidian"
            # "io.anytype.anytype"
          ])
        ];

        uninstallUnmanaged = true;
        uninstallUnused = true;

        update.auto = {
          enable = true;
          onCalendar = "daily"; # Default value: weekly
        };

        overrides = {
          global = {
            # Force Wayland by default
            # Context.sockets = ["wayland" "!x11" "!fallback-x11"]; # NOTE: Makes discord + steam crash

            Context.filesystems = [
              "/nix/store:ro"
              "${config.home.homeDirectory}/.themes:ro"
              "${config.home.homeDirectory}/.config/gtk-4.0:ro"
            ];

            Environment = {
              # Fix un-themed cursor in some Wayland apps
              XCURSOR_PATH = "/run/host/user-share/icons:/run/host/share/icons";

              # Force correct theme for some GTK apps
              GTK_THEME = config.gtk.theme.name;
            };
          };

          "io.anytype.anytype".Context = {
            filesystems = [
              "${config.home.homeDirectory}"
            ];
          };

          "com.discordapp.Discord".Context = {
            filesystems = [
              "${config.home.homeDirectory}"
            ];
          };

          "org.zotero.Zotero".Context = {
            filesystems = [
              "${config.home.homeDirectory}"
            ];
          };
        };
      };
    };

    systemd = {
      user = {
        # TODO: This has been deprecated and replaced with a bad alternative in a stupid HM update
        # tmpfiles.rules = lib.mkMerge [
        #   []
        #   (lib.mkIf (mylib.modules.contains
        #     config.services.flatpak.packages
        #     "com.discordapp.Discord") [
        #     # Fix Discord rich presence for Flatpak
        #     "L %t/discord-ipc-0 - - - - app/com.discordapp.Discord/discord-ipc-0"
        #   ])
        #   (lib.mkIf (mylib.modules.contains
        #     config.services.flatpak.packages
        #     "com.discordapp.DiscordCanary") [
        #     # Fix Discord rich presence for Flatpak
        #     "L %t/discord-ipc-0 - - - - app/com.discordapp.DiscordCanary/discord-ipc-0"
        #   ])
        # ];

        # Nicely reload system units when changing configs
        startServices = "sd-switch";
      };
    };
  }
