{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  headless,
  inputs,
  ...
}: let
  inherit (config.homemodules) packages color;

  # Qt 6 on Wayland draws the tray menu as an xdg_popup: the menu ends up in
  # the wrong place and the tray tooltip ("Account synchronization is
  # disabled") is rendered as a second floating window on top of it. Force only
  # this app onto XWayland (niri runs xwayland-satellite), where the menu is a
  # plain override-redirect window again.
  nextcloud-client-xcb = pkgs.symlinkJoin {
    name = "nextcloud-client-xcb-${pkgs.nextcloud-client.version}";
    paths = [pkgs.nextcloud-client];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/nextcloud --set QT_QPA_PLATFORM xcb
    '';
  };
in {
  options.homemodules.packages = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf packages.enable {
    # State of the applications installed below
    homemodules.impermanence.directories =
      [
        ".cache/nix"
        ".cache/nix-index"
        ".cache/nix-search-tv"
        ".local/share/direnv"
        ".local/share/zoxide"
        ".nix-package-search"
      ]
      ++ (lib.optionals (!headless) [
        ".cache/keepassxc"
        ".config/Nextcloud"
        ".config/Signal"
        ".config/Vector 35" # binaryninja-free
        # ".config/Zeal"
        ".config/feishin"
        ".config/keepassxc"
        ".config/obsidian"
        ".config/vlc"
        ".local/share/Anki2"
        ".local/share/Nextcloud"
        ".local/share/org.localsend.localsend_app"
        ".nextcloud"
        ".tableplus"
      ]);

    home.packages = with pkgs;
      lib.mkMerge [
        # Slim core CLI packages (installed on every host, including minimal/VPS)
        [
          (ripgrep.override {withPCRE2 = true;}) # fast as fuck
          gdu # Disk usage analyzer
          duf # Total disk usage viewer (for all disk overview)
          sd # Sed alternative
          fclones # Duplicate file finder
          tealdeer # Very fast tldr (so readable man)
          killall
          atool # Archive preview
          ouch # Unified compression/decompression
          file # File meta information
          unrar # Cooler WinRar
          p7zip # Zip stuff
          unzip # Unzip stuff
          progress # Find coreutils processes and show their progress
          tokei # Text file statistics in a project

          # Networking
          dig # Make DNS requests
          tcpdump # Listen in on TCP traffic
          gping # ping with graph
          curlie # curl a'la httpie
          wget # download that shit
          doggo # dns client
          rsync # cp on steroids
          rclone # Rsync for cloud
          httpie # Cool http client
          bandwhich # Network utilization
          snitch # Better netstat
          nmap
        ]

        # Extended CLI packages (skipped on minimal hosts)
        (lib.optionals (!packages.minimal) [
          exiftool
          ffmpegthumbnailer # Video thumbnails
          mediainfo # Media meta information
          ttyper # Typing test
          wiki-tui # Wikipedia

          # Nix
          nix-search-tv # Search nixpkgs, nur, nixos options and homemanager options
          nix-tree # Browse the nix store sorted by size (gdu for closures)
          inputs.nps.packages.${pkgs.stdenv.hostPlatform.system}.default # Search nixpkgs

          # Lightweight PDF utilities
          poppler-utils # pdfunite
          qpdf # lossless pdf page extraction and compression
          pdf2svg # extract vector graphics from pdf
        ])

        # Heavy cross-platform workstation / desktop tools (!headless)
        (lib.optionals (!packages.minimal && !headless) [
          ffmpeg-normalize # Normalize audio
          ffmpeg-full # I love ffmpeg
          pandoc # document converting madness
          ripdrag # drag & drop from terminal
          inputs.masssprings.packages.${stdenv.hostPlatform.system}.default
        ])

        # Slim Linux core CLI packages
        (lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          htop
          nvd # Nix rebuild diff
          lazyjournal # Journalctl viewer
          systemctl-tui
          restic # Backups
          gnumake
          just # make alternative
          jujutsu # git-like vcs
          inotify-tools
          pciutils # lspci
          lm_sensors # Readout hardware sensors
          smartmontools # Disk health
          nvme-cli # NVME disk health
          traceroute # "Follow" a packet
          sshfs # Mount remote directories via SSH
        ])

        # Extended Linux CLI packages (skipped on minimal hosts)
        (lib.optionals (pkgs.stdenv.hostPlatform.isLinux && !packages.minimal) [
          cachix
          pastel # Color tools
          nurl # Generate nix fetcher sections based on URLs
          binsider # .elf analyzer
          lurk # strace analysis
          radare2 # disassembly analyzer
          disktui
          lldb
          superfile # File manager
          hwloc # Generate CPU topology diagram
          acpica-tools # Dump ACPI tables etc.
          mp3val # Validate mp3 files
          flac # Validate flac files
          cifs-utils # Mount samba shares
          nfs-utils # Mount NFS shares

          # Run unpatched binaries on NixOS
          # Sets NIX_LD_LIBRARY_PATH and NIX_LD variables for nix-ld.
          # Usage: "nix-alien-ld -- <Executable>".
          inputs.nix-alien.packages.${pkgs.stdenv.hostPlatform.system}.nix-alien
        ])

        # Linux exclusive desktop / graphics / diagramming packages (!headless)
        (lib.optionals (pkgs.stdenv.hostPlatform.isLinux && !packages.minimal && !headless) [
          wl-clipboard
          asciicam
          xdotool
          gnome-keyring

          # Graphics / media diagnostics
          mesa-demos # OpenGL info
          wayland-utils # wayland-info
          clinfo # OpenCL info
          vulkan-tools # vulkaninfo
          libva-utils # vainfo
          vdpauinfo # Video-Decode and Presentation API for Unix info

          # Heavy image & diagramming tools
          imagemagick # Convert image (magic)
          graphviz # generate graphs from code
          d2 # generate diagrams from code
          plantuml # generate diagrams
          gnuplot # generate function plots

          # Proton
          proton-vpn
          protonmail-bridge-gui # TODO: Set this up for thunderbird (email module)

          # GUI stuff
          signal-desktop
          anki
          nextcloud-client-xcb
          keepassxc
          thunderbird # TODO: Email module
          obsidian
          # zeal # docs browser
          # zotero # NOTE: Depends on firefox version no longer in nixpkgs. Use flatpak
          vlc
          # audacity # NOTE: Broken on 2026-10-23
          # ferdium
          feishin # electron :(
          playerctl # Media player control
          czkawka-full # file deduplicator
          binaryninja-free # reverse engineering
          raddbg # RAD debugger (custom derivation)
          tableplus # database explorer
          upscayl
          # calibre # Sometimes I need to convert ebooks
          vcv-rack
          # gajim # XMPP client
          # bitwig-studio5 # My license doesn't cover this version :/
          localsend

          # Office
          xournalpp # Write with a pen, like old people
          hunspell # I cna't type
          hunspellDicts.en_US
          hunspellDicts.de_DE

          # GTK-Apps because I hate nice software
          crosspipe
          font-manager # Previews fonts, but doesn't set them
          gparted
          resources
          hyprpicker
          junction
          footage
        ])

        # Darwin exclusive packages
        (lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          macmon # Apple Silicon power/thermals/GPU TUI
        ])

        packages.extraPackages
      ];

    programs = {
      # The home-manager management tool.
      # Will only be enabled if HM is installed standalone.
      home-manager.enable = true;

      direnv = {
        enable = !packages.minimal;
        enableFishIntegration = true;
        silent = true;
        nix-direnv.enable = true;
      };

      eza = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };

      fd.enable = true;

      fzf = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };

      navi = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };

      nix-index = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
        # The wrapped nix-locate, command-not-found, and comma binaries already
        # point NIX_INDEX_DATABASE at the store path; skipping the symlink avoids
        # clobbering an existing persisted ~/.cache/nix-index/files.
        symlinkToCacheHome = false;
      };

      nix-index-database.comma.enable = true;

      yt-dlp.enable = !packages.minimal;

      zoxide = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };
    };

    # Obsidian (Electron) can fail to start (gray window) when an old V8 "Code Cache"
    # entry from an older Electron/Obsidian version is reused. Drop it on version change
    home.activation.obsidianClearStaleCodeCache = lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && !packages.minimal && !headless) (
      lib.hm.dag.entryAfter ["writeBoundary"] ''
        obsidianConfig="${config.home.homeDirectory}/.config/obsidian"
        marker="$obsidianConfig/.nix-codecache-version"
        current="${pkgs.obsidian}"

        if [ -d "$obsidianConfig" ] && [ "$(cat "$marker" 2>/dev/null)" != "$current" ]; then
          run rm -rf "$obsidianConfig/Code Cache"
          printf '%s' "$current" > "$marker"
        fi
      ''
    );
  };
}
