{
  inputs,
  hostname,
  lib,
  mylib,
  config,
  pkgs,
  system,
  username,
  headless,
  publicKeys,
  ...
}:
with mylib.networking; {
  systemmodules = {
    bootloader = {
      enable = lib.mkDefault true;

      loader =
        lib.mkDefault
        (
          if headless
          then "grub"
          else "systemd-boot"
        );
      systemd-boot.bootDevice = lib.mkDefault "/boot";
      grub.bootDevice = lib.mkDefault "/dev/sda";
    };

    desktopportal = {
      enable = lib.mkDefault (!headless);

      termfilechooser.enable = true;
      niri.enable = config.programs.niri.enable;
    };

    docker = {
      enable = lib.mkDefault true;
      podman = false;
      docker.rootless = false;
      docker.buildkit = true;
    };

    fonts = {
      enable = lib.mkDefault (!headless);

      defaultSerifFont = "Noto Serif";
      defaultSansSerifFont = "Noto Sans";
      fallbackSerifFonts = ["Noto Serif CJK SC"];
      fallbackSansSerifFonts = ["Noto Sans CJK SC"];
      defaultMonoFont = "MonoLisa Alt Script";
    };

    mime = {
      enable = lib.mkDefault (!headless);

      defaultTextEditor = "neovide.desktop";
      defaultFileBrowser = "yazi.desktop";
      defaultWebBrowser = "firefox.desktop";
      defaultPdfViewer = "org.pwmt.zathura.desktop";
      defaultImageViewer = "imv-dir.desktop";
      defaultAudioPlayer = "mpv.desktop";
      defaultVideoPlayer = "mpv.desktop";
    };

    monitoring-agent.enable = lib.mkDefault true;

    network = {
      inherit hostname;
      enable = lib.mkDefault true;

      networks = lib.mkDefault {
        # Default wildcard ethernet network for all hosts
        "50-ether" = mkSystemdNetwork "enp*" false;
      };

      # SSH ports are opened by the ssh systemmodule and the reverse
      # proxy ports by the caddy systemmodule
      allowedTCPPorts = [];
      allowedUDPPorts = [];
    };

    polkit.enable = lib.mkDefault true;

    ssh = {
      enable = lib.mkDefault true;
      allowedUsers = [username];
    };

    sops-nix.bootSecrets = [
      "user-password"
    ];
  };

  # Only declared when using the shared homelab secrets file.
  sops = lib.mkIf (config.systemmodules.sops-nix.enable && config.systemmodules.sops-nix.useSharedSecrets) {
    # Used by the nix.conf template below
    secrets."nix-github-token" = {};

    # Write the nix user config file here so we have secrets access
    templates."nix.conf" = {
      owner = config.users.users.${username}.name;
      group = config.users.users.${username}.group;
      content = ''
        access-tokens = github.com=${config.sops.placeholder.nix-github-token}
      '';
    };
  };

  # Enable flakes + Determinate Nix features (lazy trees, parallel eval)
  nix = lib.mkMerge [
    (mylib.nixos.mkCommonNixSettings username)
    (lib.mkIf config.determinate.enable {
      settings = {
        lazy-trees = true;
        eval-cores = 0; # Use all available cores for parallel evaluation
      };
    })
  ];

  # Bootloader/Kernel stuff
  boot = {
    kernelPackages = lib.mkDefault pkgs.linuxPackages;
    # Mitigations cost performance on the desktop, but the headless hosts are
    # only reachable from the LAN / through the VPS, so keep them there.
    kernelParams = lib.optionals (!headless) ["mitigations=off"];

    # Make /tmp volatile
    # NOTE: Setting this to true can lead to large derivations running out of tmp space
    tmp.useTmpfs = false;
  };

  security = {
    protectKernelImage = true;
    rtkit.enable = !headless;
    sudo.enable = true;
    pam.services.swaylock = lib.mkIf config.programs.niri.enable {};
  };

  documentation = {
    # NOTE: Disable this while configuring stuff, it's slow
    enable = false;
    man.enable = config.documentation.enable;
    man.cache.enable = true; # Slow but needed for neovim man picker
    info.enable = config.documentation.enable;
    dev.enable = config.documentation.enable;
    doc.enable = config.documentation.enable;
    nixos = {
      enable = config.documentation.enable;
      includeAllModules = true;
    };
  };

  # Set your time zone.
  time = {
    timeZone = "Europe/Berlin";
    hardwareClockInLocalTime = false;
  };

  # Select internationalisation properties.
  i18n = let
    en = "en_US.UTF-8";
    de = "de_DE.UTF-8";
  in {
    defaultLocale = en;

    extraLocaleSettings = {
      LC_ADDRESS = de;
      LC_IDENTIFICATION = de;
      LC_MEASUREMENT = de;
      LC_MONETARY = de;
      LC_NAME = de;
      LC_NUMERIC = de;
      LC_PAPER = de;
      LC_TELEPHONE = de;
      LC_TIME = de;
    };

    # https://github.com/NixOS/nixpkgs/issues/179486
    supportedLocales = ["${en}/UTF-8" "${de}/UTF-8"];
  };

  # console = lib.mkIf headless {
  console = {
    earlySetup = true;
    useXkbConfig = true;
    packages = [pkgs.terminus_font];
    font = "ter-220b";

    # Normal      Bright
    # --------    -------
    # 0 Black      8 Black
    # 1 Red        9 Red
    # 2 Yellow    10 Yellow
    # 3 Green     11 Green
    # 4 Blue      12 Blue
    # 5 Magenta   13 Magenta
    # 6 Cyan      14 Cyan
    # 7 White     15 White
    colors = let
      color = config.home-manager.users.${username}.homemodules.color;
    in [
      # 0 - 7
      "000000" # Dark black
      color.hex.red
      color.hex.green
      color.hex.yellow # Swapped with green for kitty consistency
      color.hex.blue
      color.hex.pink
      color.hex.teal
      color.hex.text # Dark white

      # 8 - 15
      color.hex.surface2 # Light black
      color.hex.red
      color.hex.green
      color.hex.yellow # Swapped with green for kitty consistency
      color.hex.blue
      color.hex.pink
      color.hex.teal
      "ffffff" # Light white
    ];
  };

  # Define a user account. Password is set from sops-nix secrets automatically.
  users.mutableUsers = false; # Users are always overridden by stuff defined here
  users.users.${username} = {
    isNormalUser = true;
    # The password hash comes from sops: on the regular hosts from the shared
    # secrets.yaml (systemmodules.sops-nix), on the WSL hosts from their own
    # secrets file (system/wslix, system/wslren). The hosts that declare the
    # secret also get the password, which makes sudo ask for it.
    hashedPasswordFile =
      lib.mkIf (config.sops.secrets ? "user-password")
      config.sops.secrets.user-password.path;
    description = "Christoph";
    group = "users";
    uid = 1000;
    home = "/home/${username}";
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "video"
      "camera"
      "pipewire"
      "realtime"
      "gamemode"
      "docker"
      "podman"
      "adbusers"
      "scanner"
      "lp"
      "libvirtd"
    ];
    shell = pkgs.fish;

    openssh.authorizedKeys.keys = [
      publicKeys.${username}.ssh
    ];

    # We do this with HomeManager
    # packages = with pkgs; [];
  };

  users.groups."users".gid = 100;

  # Base system packages available even without a user profile.
  environment.systemPackages =
    (with pkgs; [
      wget
      mprocs # run multiple processes in single terminal window, screen alternative
      procs # Better ps
      procps # pgrep, pkill
      killall
      slirp4netns # user network namespaces
      wireguard-tools
    ])
    ++ lib.optionals config.documentation.enable (with pkgs; [
      man-pages
      man-pages-posix
    ])
    ++ lib.optionals (!headless) (with pkgs; [
      iw
      parted # partition manager
      exfat
      exfatprogs
      android-tools
      # iPhone tethering + mounting
      libimobiledevice
      ifuse
      usbmuxd
    ]);

  # It is preferred to use the module (if it exists) over environment.systemPackages,
  # as some extra configs are applied.
  # I would prefer to use HomeManager for some of these but the modules don't exist (yet).
  programs = {
    command-not-found.enable = false; # Replaced by nix-index-database in HM
    dconf.enable = !headless;
    firejail.enable = lib.mkDefault (!headless);
    fuse.userAllowOther = true; # Allow users to mount e.g. samba shares (cifs)
    git.enable = true;
    # kdeconnect.enable = !headless; # Use this instead of HM for firewall setup
    neovim.enable = true;
    nix-ld.enable = true; # Load dynamically linked executables

    fish = {
      enable = true;
      generateCompletions = config.documentation.enable;
    };

    gnupg.agent = {
      enable = false;
      enableBrowserSocket = true;
      enableExtraSocket = true;
      enableSSHSupport = true;
    };

    gpu-screen-recorder.enable = !headless;

    nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep 3";
      flake = "/home/${username}/NixFlake";
    };

    niri = {
      enable = !headless;
      package = pkgs.niri;
      # package = pkgs.niri-unstable; # TODO: Can remove this again once niri-flake is updated for 25.11
    };

    ssh.startAgent = true; # Use gnupg
    starship.enable = true;
    xwayland.enable = !headless;
  };

  # State of the services enabled below
  systemmodules.impermanence = {
    directories =
      lib.optionals config.services.flatpak.enable ["/var/lib/flatpak"]
      ++ lib.optionals config.services.chrony.enable ["/var/lib/chrony"];

    userDirectories = [
      ".local/share/keyrings" # gnome-keyring
      ".local/state/wireplumber" # pipewire
    ];
  };

  # List services that you want to enable:
  services = {
    # Enable sound with pipewire.
    pipewire = {
      enable = !headless;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = false;
      wireplumber.enable = true;
    };
    pulseaudio.enable = false; # Get off my lawn

    # Enable the X11 windowing system.
    xserver = {
      enable = !headless;

      # Startx replaces the displaymanager so default (lightdm) isn't used, start to shell
      displayManager.startx.enable = true;

      wacom.enable = true;
    };

    # Enable touchpad support (enabled default in most desktopManager).
    libinput.enable = !headless;

    # Trims the journal if too large
    journald.settings.Journal = {
      SystemMaxUse = "50M";
    };

    acpid.enable = lib.mkDefault true;
    dbus.enable = true;
    flatpak.enable = lib.mkDefault (!headless);
    fstrim.enable = lib.mkDefault true; # SSD
    fwupd.enable = lib.mkDefault (!headless);
    chrony.enable = lib.mkDefault true;
    gvfs.enable = lib.mkDefault (!headless); # Network shares, cover art caching, ...
    udev.packages = lib.optionals (!headless) (with pkgs; [
      usb-blaster-udev-rules # For Intel Quartus
    ]);

    gnome.gnome-keyring.enable = lib.mkDefault (!headless); # Apps (e.g. nextcloud) require this
    gnome.gcr-ssh-agent.enable = false;

    # Desktop responsiveness & latency tuning (scx_lavd + ananicy-cpp)
    scx-loader = {
      enable = lib.mkDefault (!headless);
      config = {
        default_sched = "scx_lavd";
        default_mode = "Auto";
      };
    };

    ananicy = {
      enable = lib.mkDefault (!headless);
      package = pkgs.ananicy-cpp;
      rulesProvider = pkgs.ananicy-rules-cachyos;
    };
  };

  # Compressed in-RAM swap (prioritized ahead of disk swap)
  zramSwap = {
    enable = lib.mkDefault (!headless);
    algorithm = "zstd";
    priority = 100;
  };
}
