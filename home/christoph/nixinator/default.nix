# Here goes the stuff that will only be enabled on the desktop
{
  pkgs,
  nixosConfig,
  config,
  hostname,
  lib,
  mylib,
  username,
  inputs,
  ...
}: {
  config = {
    # Real path (not the ~/NixFlake symlink) so nixd's builtins.getFlake resolves cleanly
    paths.nixflake = "${config.home.homeDirectory}/.nextcloud/NixFlake";

    homemodules = {
      agentic = {
        enable = true;
        mcp.sdrangel = true;
      };

      # State of the desktop apps installed in home.packages below
      impermanence.directories = [
        ".MakeMKV"
        ".config/RimStack"
        ".config/blender" # Installed through Steam
        ".config/f4exb"
        ".config/jellyfin-mpv-shim"
        ".config/obs-studio"
        ".config/sdrpp"
        ".config/welle.io"
        ".local/share/Hytale"
        ".local/share/Rack2" # Predecessor of RimStack
        ".local/share/RimStack"
        ".local/share/f4exb"
        ".local/share/hytale-launcher"
        ".local/share/io.github.CyberTimon.RapidRAW"
        ".local/share/jellyfin-desktop"
        ".local/share/net.lrclib.lrcget"
        ".local/share/xemu-lgb"
        ".local/share/LRCGET"
        ".tiddl"
      ];

      btop.cuda = true;

      # This has been relocated here from the default config,
      # because it forces en-US keyboard layout.
      fcitx.enable = true;

      helix.enable = true;

      neovim = {
        vimtexPdfViewer = "sioyek";

        extraTerminals.failnix = {
          cmd = "cd ${config.home.homeDirectory}/Notes/TU/MastersThesis/FailNix && nix develop --command bash -c 'perl ./scripts/menu.pl'";
          key = "<leader>.";
          desc = "Show FailNix";
        };
      };

      niri = {
        workspaces = {
          "1".open-on-output = "DP-1";
          "2".open-on-output = "DP-1";
          "3".open-on-output = "DP-1";
          "4".open-on-output = "DP-1";
          "5".open-on-output = "DP-1";
          "6".open-on-output = "DP-1";
          "7".open-on-output = "DP-1";
          "8".open-on-output = "DP-1";
          "9".open-on-output = "DP-1";
          "10".open-on-output = "DP-2";
        };

        outputs = {
          "DP-1" = {
            focus-at-startup = {};
            mode = "3440x1440@164.999";
            variable-refresh-rate._props.on-demand = true;
            position._props = {
              x = 1920;
              y = 0;
            };
          };
          "DP-2" = {
            mode = "1920x1080@60.0";
            position._props = {
              x = 0;
              y = 0;
            };
          };
        };
      };

      waybar = {
        monitors = ["DP-1" "DP-2"];
        mprisMonitors = ["DP-1"];
        showGpu = true;
        showSystemdFailed = true;
        networkInterface = "enp8s0";
      };
      vscode.enable = true;
      yazi.extraKeymaps = [
        {
          on = ["g" "m"];
          run = ''cd ~/Notes/TU/MastersThesis'';
          desc = "Go to MastersThesis";
        }
      ];
      zed.enable = true;
    };

    home = {
      packages = with pkgs; [
        # Intel FPGA design software
        # quartus-prime-lite

        # jetbrains.clion
        # jetbrains.rust-rover
        # jetbrains.pycharm-professional
        # jetbrains.idea-ultimate
        # jetbrains.webstorm
        # jetbrains.rider
        # ghidra # launch with _JAVA_AWT_WM_NONREPARENTING=1 (use programs.ghidra)
        # zed-editor # Using module
        # vscode # Using module

        # Unity Stuff
        # unityhub
        # rider-unity
        # dotnetCore
        # mono
        # steam-run-free # nix-alien doesn't seem to run unity apps, this does...

        # (blender.override {cudaSupport = true;}) # Installed through steam
        # godot_4
        # (obs-studio.override {cudaSupport = true;})
        kdePackages.kdenlive
        # davinci-resolve
        # ladybird
        krita
        makemkv
        lrcget
        # msty
        jellyfin-desktop
        # jellyfin-mpv-shim
        tiddl # Tidal downloader
        picard # Musicbrainz tagger
        # handbrake # FFMPEG frontend # TODO: Broken on 2026-10-23
        # teamspeak6-client
        rapidraw
        # darktable # Doesn't support nikon high compressed
        # rawtherapee # Doesn't support nikon high compressed
        # art # Doesn't support nikon high compressed
        go-mtpfs
        # comfyui-desktop # Custom derivation
        vcv-rack
        upscayl
        audacity
        raddbg # RAD debugger (custom derivation)
        # binaryninja-free # reverse engineering
        # tableplus # database explorer
        # calibre # Sometimes I need to convert ebooks
        # gajim # XMPP client
        # bitwig-studio5 # My license doesn't cover this version :/

        # virt-manager # use system program option
        # virt-viewer
        # gnome-boxes # doesn't list VMs imported using virsh

        rimstack # Rimworld mod manager (custom derivation)
        sdrangel # Multi-mode SDR receiver/decoder (DMR, ADS-B, AIS, etc.)
        sdrpp # SDR receiver GUI
        welle-io # DAB/DAB+ radio receiver
        wmbusmeters # Wireless M-Bus utility meters (also exposes rtl_wmbus & rtl_433)
        inputs.hytale-launcher.packages.${pkgs.stdenv.hostPlatform.system}.default
        xemu-8bit # Commodore/Mega65 emulator
        eduvpn-client # TU Dortmund
      ];

      file = lib.mkMerge [
        {
          # ".local/share/applications/jetbrains-rider.desktop".source = let
          #   desktopFile = pkgs.makeDesktopItem {
          #     name = "jetbrains-rider";
          #     desktopName = "Rider";
          #     exec = "\"${rider-unity}/bin/rider\"";
          #     icon = "rider";
          #     type = "Application";
          #     # Don't show desktop icon in search or run launcher
          #     extraConfig.NoDisplay = "true";
          #   };
          # in "${desktopFile}/share/applications/jetbrains-rider.desktop";

          ".var/app/com.valvesoftware.Steam/config/MangoHud/MangoHud.conf".source =
            ../../../config/mangohud/MangoHud.conf;
        }
        (lib.optionalAttrs (mylib.modules.contains config.home.packages pkgs.makemkv) {
          ".MakeMKV/settings.conf".source =
            config.lib.file.mkOutOfStoreSymlink
            "${nixosConfig.sops.templates."makemkv-settings.conf".path}";
        })
      ];

      # Nextcloud syncs a single real directory (~/.nextcloud). The directories
      # in $HOME are symlinks pointing into it: symlinks inside the sync tree
      # are ignored by the client, so the real directories have to be on the
      # .nextcloud side.
      #
      # This has to run before linkGeneration, which is where home.file creates
      # e.g. ~/Notes/Obsidian/Chriphost/.obsidian/snippets/*.css. Without the
      # ordering the two entries race and the symlink is skipped whenever those
      # files got created first, because the directory is non-empty by then.
      activation.nextcloudSyncLinks = lib.hm.dag.entryBetween ["linkGeneration"] ["writeBoundary"] ''
        if [ ! -d "$HOME/.nextcloud" ]; then
          echo "nextcloud: $HOME/.nextcloud is missing, not creating the sync links" >&2
        else
          for name in Documents NixFlake Notes Pictures Projects Public; do
            link="$HOME/$name"
            target="$HOME/.nextcloud/$name"

            if [ -L "$link" ]; then
              continue
            fi

            # rmdir refuses non-empty directories, so anything that still
            # holds data is left alone instead of being replaced.
            if [ -e "$link" ] && ! ${pkgs.coreutils}/bin/rmdir "$link" 2>/dev/null; then
              echo "nextcloud: not linking $link (non-empty), move its contents to $target first" >&2
              continue
            fi

            # A dangling link would break activation as soon as home.file
            # tries to create something below it.
            run ${pkgs.coreutils}/bin/mkdir -p "$target"
            run ${pkgs.coreutils}/bin/ln -s "$target" "$link"
          done
        fi
      '';

      # Do not change.
      # This marks the version when NixOS was installed for backwards-compatibility.
      stateVersion = "26.11";
    };

    # Cyberpunk 2077 NXM handler
    xdg.desktopEntries."modorganizer2-nxm-handler-cyberpunk" = {
      type = "Application";
      categories = ["Game"];
      name = "Mod Organizer 2 NXM Handler (Cyberpunk 2077)";
      mimeType = ["x-scheme-handler/nxm"];
      exec = let
        # Paths seen from inside the Flatpak Steam sandbox
        steam = "$HOME/.steam/steam";
        steamapps = "$HOME/Games/SteamLibrary/steamapps";
        proton = "Proton - Experimental";

        # Runs inside flatpak's sandbox
        innerCommand = ''
          export STEAM_COMPAT_CLIENT_INSTALL_PATH="${steam}"
          export STEAM_COMPAT_DATA_PATH="${steamapps}/compatdata/1091500"
          exec "${steam}/steamapps/common/${proton}/proton" run \
            "$HOME/Games/CyberpunkMO2/nxmhandler.exe" "$1"
        '';

        # Important: Run through flatpak's/steam's runtimes
        nxmHandler = pkgs.writeShellScript "cyberpunk-nxm-handler" ''
          exec flatpak run --command=sh com.valvesoftware.Steam -c ${lib.escapeShellArg innerCommand} _ "$1"
        '';
      in "${nxmHandler} %u";
    };

    services = {
      flatpak = {
        packages = [
          "com.valvesoftware.Steam"
          "com.valvesoftware.Steam.Utility.steamtinkerlaunch"
          "org.freedesktop.Platform.VulkanLayer.gamescope/x86_64/25.08" # TODO: Doesn't work
          "org.freedesktop.Platform.VulkanLayer.MangoHud/x86_64/25.08"
          "io.github.Foldex.AdwSteamGtk"
          "com.vysp3r.ProtonPlus"
          "com.github.Matoking.protontricks"
          # "net.davidotek.pupgui2"

          "org.prismlauncher.PrismLauncher"
          "com.usebottles.bottles"
          "io.github.lawstorant.boxflat"

          # "org.onlyoffice.desktopeditors"

          # "com.unity.UnityHub"
        ];

        overrides = {
          "org.prismlauncher.PrismLauncher".Context = {
            filesystems = [
              "${config.home.homeDirectory}/Downloads"

              "/tmp" # To allow temporary world folder creation for datapack installation
            ];
          };

          "com.github.Matoking.protontricks".Context = {
            filesystems = [
              "${config.home.homeDirectory}/.var/app/com.valvesoftware.Steam"
              "${config.home.homeDirectory}/Games"
            ];
          };

          "com.valvesoftware.Steam" = {
            Environment = {
              PATH = "/app/bin:/app/utils/bin:/usr/bin:/usr/lib/extensions/vulkan/gamescope/bin";
            };
            Context = {
              filesystems = [
                "${config.home.homeDirectory}/Games"

                # This is Proton-GE installed from flatpak. ProtonUpQT doesn't require it.
                "/var/lib/flatpak/runtime/com.valvesoftware.Steam.CompatibilityTool.Proton-GE"

                # This is gamescope installed from flatpak
                "/usr/lib/extensions/vulkan/gamescope/bin"

                # So ModOrganizer2 can load this plugin symlinked from here
                "${config.home.homeDirectory}/.nextcloud/Projects/ModOrganizer2_Cyberpunk_Plugin"
              ];
            };
          };

          "com.valvesoftware.Steam.Utility.steamtinkerlaunch".Context = {
            filesystems = [
              "${config.home.homeDirectory}/.var/app/com.valvesoftware.Steam"
              "${config.home.homeDirectory}/Games"
            ];
          };

          "net.davidotek.pupgui2".Context = {
            filesystems = [
              "${config.home.homeDirectory}/.var/app/com.valvesoftware.Steam"
              "${config.home.homeDirectory}/Games"
            ];
          };

          "com.vysp3r.ProtonPlus".Context = {
            filesystems = [
              "${config.home.homeDirectory}/.var/app/com.valvesoftware.Steam"
              "${config.home.homeDirectory}/Games"
            ];
          };

          "com.usebottles.bottles".Context = {
            filesystems = [
              "${config.home.homeDirectory}/.var/app/com.valvesoftware.Steam"
              "${config.home.homeDirectory}/Games"
            ];
          };

          "com.unity.UnityHub".Context = {
            filesystems = [
              "${config.home.homeDirectory}/Unity"
              "${config.home.homeDirectory}/.nextcloud/Projects"
            ];
          };
        };
      };
    };
  };
}
