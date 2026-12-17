{
  lib,
  mylib,
  pkgs,
  username,
  config,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./disks.nix

    # General services
    ../services/docker/fileflows-node.nix
    (import ../services/docker/arcane-agent.nix {
      tokenSecret = "arcane-agent-nixinator-key";
      backupsPath = "/home/${username}/Arcane";
    })
  ];

  # Append this to the default config set from mkCommonNixSettings
  # in lib/nixos. The gccarch-znver4 is required for the host-specific
  # platform config (gcc.arch = znver4) in flake.nix
  nix.settings.system-features = [
    "nixos-test"
    "benchmark"
    "big-parallel"
    "kvm"
    "gccarch-znver4"
  ];

  systemmodules = {
    bootloader = {
      # Secure boot
      loader = "lanzaboote";
    };

    impermanence.enable = true;

    # State of btrfs (autoScrub below) and libvirt
    impermanence.directories = [
      "/var/lib/btrfs"
      "/var/lib/libvirt"
    ];

    # Stored directly under /persist without an impermanence bind mount
    impermanence.directPaths = [
      "/var/lib/mysql"
    ];

    # Ghidra's user settings (programs.ghidra below)
    impermanence.userDirectories = [".config/ghidra"];

    # Declarative live-OS VMs (immutable images, no state at all)
    vm = {
      enable = true;

      live.tails = {
        source = let
          tailsVersion = "7.16";
        in {
          url = "https://mirror.bouwhuis.network/tails/tails/stable/tails-amd64-${tailsVersion}/tails-amd64-${tailsVersion}.img";
          hash = "sha256-e+9FuarUMObCu/14wwxaetLxQ9SYoAK5a4iBShjFKh0=";
        };

        media = "disk";
        diskSize = 8192;
        memorySize = 8192;
        cores = 4;
      };
    };

    # Binary cache for servenix and thinknix
    nix-cache.enable = true;

    network = {
      useNetworkManager = true;
      nameservers = ["192.168.86.26"];
      vpn.enable = true;

      # NetworkManager profiles
      # Run "nix run github:Janik-Haag/nm2nix | nix run github:kamadorueda/alejandra"
      # in /etc/NetworkManager/system-connections/
      profiles = {
        "10-ether-2_5G" = mylib.networking.mkStaticNetworkManagerProfile {
          id = "Wired 2.5G";
          interface = "enp8s0";
          ip = "192.168.86.50/24";
          router = "192.168.86.5";
          # nameserver = "192.168.86.26;8.8.8.8;"; # Google fallback
          nameserver = "192.168.86.26;";
          ip6 = "fd00::32/64";
          # router6 = "fd00::5"; # Should be configured automatically
          # nameserver6 = "2001:4860:4860::8888;2001:4860:4860::8844;"; # Google
          nameserver6 = "fd00::1a;";
          priority = 10; # Rather connect to 2.5G than to 1G
        };
        "10-ether-1G" = mylib.networking.mkStaticNetworkManagerProfile {
          id = "Wired 1G";
          interface = "enp5s0";
          ip = "192.168.86.50/24";
          router = "192.168.86.5";
          # nameserver = "192.168.86.26;8.8.8.8;"; # Google fallback
          nameserver = "192.168.86.26;";
          ip6 = "fd00::32/64";
          # router6 = "fd00::5"; # Should be configured automatically
          # nameserver6 = "2001:4860:4860::8888;2001:4860:4860::8844;"; # Google
          nameserver6 = "fd00::1a;";
        };
      };

      allowedTCPPorts = with mylib.ports.nixinator; [
        fail
        devSvelte
        devPocketbase
        localsend
      ];

      allowedUDPPorts = with mylib.ports.nixinator; [
        fail
        localsend
      ];
    };

    restic = {
      enable = true;

      paths = ["/persist"];

      # /persist already contains the state of every service (it's the
      # impermanence bind mount source), so don't add the service paths again.
      includeServicePaths = false;

      extraBackupArgs = [
        "--one-file-system" # Nothing outside /persist
        "--exclude-caches" # Excludes marked cache directories
        "--cleanup-cache" # Auto remove old cache directories
        "--exclude=/persist/home/${username}/.var/app" # flatpak
        "--exclude=/persist/home/${username}/.lmstudio/models"
        "--exclude=/persist/home/${username}/.cache"
        "--exclude=/persist/var/cache"
      ];

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 3"
      ];

      randomizedDelaySec = "5h";
      createWrapper = true;
    };

    # When connecting from outside, do a proxyjump to this port
    ssh.port = mylib.ports.nixinator.ssh;

    # Every external SSH client arrives as 10.10.10.1 through WireGuard,
    # so fail2ban and OpenSSH's PerSourcePenalties cannot distinguish a bot
    # from a legitimate login and ban the proxy itself.
    # Because the VPS already runs fail2ban, bots should not reach nixinator,
    # So keep this disabled for now.
    # ssh.trustedSources = ["10.10.10.1/32"];
  };

  users.users.${username} = {
    # Dedicated key for the Nix remote builder used by servenix/thinknix.
    # Restricted to the store-serving protocol.
    openssh.authorizedKeys.keys = [
      ''command="nix-store --serve --write",no-agent-forwarding,no-port-forwarding,no-pty,no-user-rc,no-X11-forwarding ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICfoH83jY9OGFSnDhy8oOnJ2mZAyxpOAE4mJ96iHZJWi builder@nixos''
    ];
    # Non-root USB access for RTL-SDR (hardware.rtl-sdr.enable below)
    extraGroups = ["plugdev"];
  };

  # RTL-SDR udev rules and DVB-T kernel module blacklist
  hardware.rtl-sdr.enable = true;

  # NOTE: Sops needs the keys before impermanence kicks in
  #       so we have to link to /persist directly...
  sops.age.keyFile = "/persist/home/${username}/.secrets/age/age.key";

  sops.secrets."makemkv-app-key" = {};

  sops.templates."makemkv-settings.conf" = {
    owner = config.users.users.${username}.name;
    content = ''
      app_Key = "${config.sops.placeholder.makemkv-app-key}"
      sdf_Stop = ""
    '';
  };

  boot = {
    kernelPackages = pkgs.linuxPackages_zen;
    # kernelPackages = pkgs.linuxPackages_latest;

    # Wait for early NVIDIA KMS (boot.initrd.kernelModules) so bootvine's kmscon
    # opens nvidia-drm at native resolution instead of the 800x600 simpledrm fb,
    # and start bootvine before LUKS unlock so the plain console password prompt
    # never flashes on tty1 before bootvine takes over.
    initrd.systemd.services.bootvine = {
      after = ["systemd-modules-load.service"];
      before = ["cryptsetup-pre.target" "systemd-cryptsetup@crypted.service"];
    };

    # Keep the kernel/initrd console silent until bootvine takes over (bootvine
    # still shows unit failures, and errors with loglevel < 3 still print).
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "rd.systemd.show_status=auto"
      "rd.udev.log_level=3"
      "udev.log_level=3"
      "vt.global_cursor_default=0"
    ];
    # plymouth = {
    #   enable = false;
    #   font = "${pkgs.monolisa}/share/fonts/truetype/MonoLisa-AltPars-Straight.ttf";
    #   logo = "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png";
    #
    #   theme = "colorful_sliced";
    #   themePackages = with pkgs; [
    #     # By default we would install all themes
    #     (adi1090x-plymouth-themes.override {
    #       selected_themes = ["colorful_sliced"];
    #     })
    #   ];
    # };
  };

  environment.systemPackages = with pkgs; [
    spice
    spice-gtk
    kmscon # needed in addition to services.kmscon for kmscon-launch-gui
  ];

  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        # ovmf.enable = true; # deprecated
        swtpm.enable = true;
        runAsRoot = true;
      };
    };
    spiceUSBRedirection.enable = true;
  };

  networking.firewall.trustedInterfaces = ["virbr0"]; # libvirt

  networking.firewall.extraInputRules = ''
    ip saddr 192.168.86.25 tcp dport { ${toString mylib.ports.nixinator.smartctlExporter}, ${toString mylib.ports.nixinator.nvidiaGpuExporter} } accept
  '';

  systemd.services.prometheus-nvidia-gpu-exporter.serviceConfig.SupplementaryGroups = ["video"];

  programs = {
    ausweisapp = {
      enable = true;
      openFirewall = true; # Directly set port in firewall
    };

    # TODO: Doesn't work with steam flatpak
    # gamescope = {
    #   enable = true;
    #   enableWsi = true;
    # };

    ghidra = {
      enable = true;
      gdb = true;
    };

    gphoto2.enable = true;

    steam.platformOptimizations.enable = true; # From nix-gaming module
    virt-manager.enable = true;
  };

  services = {
    # Cool boot screen
    bootvine = {
      enable = true;
      kmscon.enable = true;
    };

    kmscon = {
      # Use kmscon-launch-gui niri-session to start niri with kmscon enabled
      enable = true;
      useXkbConfig = true;
      config = {
        # Primary + fallback font pair is not supported so we can't use MonoLisa
        # (bootvine needs the glyphs...)
        font-name = "JetBrainsMono Nerd Font Mono";
        # Auto (0) picks ~36px on 1440p (40 rows); 18px is closer to kitty's 12pt.
        font-size = 18;
        # Drive only the largest monitor (DP-1, 3440x1440) instead of mirroring
        # a shared grid constrained by the 16:9 secondary (DP-2, 1920x1080).
        multi-monitor = "largest";
      };
    };

    prometheus.exporters.smartctl = {
      enable = true;
      listenAddress = "0.0.0.0";
      port = mylib.ports.nixinator.smartctlExporter;
    };

    prometheus.exporters.nvidia-gpu = {
      enable = true;
      listenAddress = "0.0.0.0";
      port = mylib.ports.nixinator.nvidiaGpuExporter;
    };

    udev.packages = [pkgs.steam-devices-udev-rules];

    # desktopManager.plasma6.enable = true;
    # displayManager.gdm.enable = true; # Somehow, Plasma's own manager didn't work

    btrfs.autoScrub = {
      enable = true;
      interval = "weekly";
      fileSystems = ["/"];
    };

    mysql = {
      enable = true;
      package = pkgs.mariadb;
      dataDir = "/persist/var/lib/mysql";
      settings.mysqld = {
        bind-address = "127.0.0.1";
        port = mylib.ports.nixinator.mariadb; # 3306 is taken by the Mars SSH tunnel
      };
      # NOTE: Create local dev users imperatively or via unix-socket auth
      #       instead of embedding plaintext credentials in /nix/store.
    };

    xserver = {
      # Configure keymap in X11
      xkb.layout = "us";
      xkb.variant = "altgr-intl";

      videoDrivers = ["nvidia"]; # NVIDIA
    };
  };

  # The current system was installed on 22.05, do not change.
  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.11"; # Did you read the comment?
}
