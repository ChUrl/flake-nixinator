{
  self,
  lib,
  mylib,
  pkgs,
  username,
  config,
  inputs,
  publicKeys,
  hostname,
  ...
}: {
  nix = mylib.nixos.mkCommonNixSettings username;

  networking = {
    hostName = "${hostname}";
    localHostName = "${hostname}";
    computerName = "${hostname}";

    applicationFirewall = {
      enable = true;
      enableStealthMode = false;
      allowSigned = true;
      allowSignedApp = true;
      blockAllIncoming = false;
    };

    knownNetworkServices = [
      "Wi-Fi"
      "Thunderbolt Bridge"
    ];

    # Let Wi-Fi DHCP provide DNS so the laptop works cleanly off the home LAN.
    # wg-quick = {};
  };

  power = {
    # restartAfterFreeze = false;
    # restartAfterPowerFailure = false;

    sleep = {
      computer = 10; # 10 minutes until sleep
      display = 5;
      harddisk = 5;
    };
  };

  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true; # Allow Touch ID inside tmux
  };

  system = {
    primaryUser = "${username}";

    defaults = {
      dock = {
        autohide = true;
        expose-group-apps = false;
        largesize = 70;
        magnification = true;
        mineffect = "scale";
        minimize-to-application = true;
        mru-spaces = false; # Keep Space order fixed for Paneru Mod+1..9
        show-process-indicators = true;
        show-recents = false;
        showAppExposeGestureEnabled = true;
        tilesize = 55;
        wvous-br-corner = 14; # Bottom-Right Hot Corner: Quick Note

        # Uncomment to manage pinned Dock items declaratively (replaces manual edits on rebuild):
        # persistent-apps = [
        #   "/Users/${username}/Applications/Home Manager Apps/kitty.app"
        #   "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        #   "/Applications/Ground News.app"
        #   "/Applications/Obsidian.app"
        #   "/Applications/OpenCode.app"
        #   "/Applications/Antigravity.app"
        #   "/Applications/Streamyfin.app"
        #   "/Applications/Nikon Software/NX Studio/NX Studio.app"
        #   "/Applications/Signal.app"
        #   "/Applications/KeePassium.app"
        # ];
      };

      finder = {
        AppleShowAllExtensions = true;
        FXDefaultSearchScope = "SCcf"; # Search current folder
        FXEnableExtensionChangeWarning = false;
        FXPreferredViewStyle = "Nlsv"; # List view
        FXRemoveOldTrashItems = true;
        NewWindowTarget = "Home";
        ShowExternalHardDrivesOnDesktop = true;
        ShowHardDrivesOnDesktop = false;
        ShowPathbar = true;
        ShowRemovableMediaOnDesktop = true;
        ShowStatusBar = false;
        _FXSortFoldersFirst = true;
        _FXSortFoldersFirstOnDesktop = false;
      };

      NSGlobalDomain = {
        _HIHideMenuBar = true;
        AppleInterfaceStyleSwitchesAutomatically = true;
        AppleShowAllExtensions = true;
        AppleWindowTabbingMode = "always";
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        NSTableViewDefaultSizeMode = 2;
        "com.apple.sound.beep.feedback" = 1;
        "com.apple.springing.delay" = 0.5;
        "com.apple.springing.enabled" = true;
        "com.apple.swipescrolldirection" = true;
        "com.apple.trackpad.forceClick" = true;
      };

      WindowManager = {
        AppWindowGroupingBehavior = true;
        AutoHide = false;
        EnableStandardClickToShowDesktop = false;
        EnableTiledWindowMargins = false;
        GloballyEnabled = false;
        HideDesktop = false;
        StageManagerHideWidgets = true;
        StandardHideWidgets = false;
      };

      menuExtraClock = {
        ShowAMPM = true;
        ShowDate = 0;
        ShowDayOfWeek = true;
      };

      controlcenter = {
        Bluetooth = true;
      };

      SoftwareUpdate = {
        AutomaticallyInstallMacOSUpdates = true;
      };

      screencapture = {
        disable-shadow = true;
        location = "/Users/${username}/Pictures/Screenshots";
        type = "png";
      };

      trackpad = {
        ActuateDetents = true; # Haptic feedback
        ActuationStrength = 1;
        Clicking = true; # Tap to click
        Dragging = true; # Double tap to drag
        TrackpadRightClick = true;
        TrackpadPinch = true;
      };

      CustomUserPreferences = {
        NSGlobalDomain = {
          AppleActionOnDoubleClick = "Fill";
          AppleLanguages = ["en-US" "de-DE"];
          AppleLocale = "en_US@rg=dezzzz";
          WebAutomaticSpellingCorrectionEnabled = false;
        };
        "com.apple.controlcenter" = {
          AutoHideMenuBarOption = 2;
        };
        "com.lwouis.alt-tab-macos" = {
          appearanceSize = 2;
          appearanceStyle = 0;
          captureWindowsInBackground = false;
          nextWindowGesture = 1;
          previewFocusedWindow = false;
          showWindowlessApps = 1;
          updatePolicy = 0;
          windowDisplayDelay = 100;
        };
      };
    };

    keyboard = {
      enableKeyMapping = true;
      swapLeftCtrlAndFn = false;
      swapLeftCommandAndLeftAlt = false;
    };

    activationScripts.postActivation.text = ''
      # Ensure the screenshot directory exists (macOS silently falls back to Desktop otherwise).
      install -d -o ${username} -g staff "/Users/${username}/Pictures/Screenshots"

      # Disable macOS Spotlight (Cmd+Space, symbolic hotkey 64) without overwriting
      # the rest of AppleSymbolicHotKeys (CustomUserPreferences replaces the whole dict).
      launchctl asuser "$(id -u -- ${username})" sudo --user=${username} -- \
        defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
        '<dict><key>enabled</key><false/></dict>'
      launchctl asuser "$(id -u -- ${username})" sudo --user=${username} -- \
        /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    '';
  };

  users.users.${username} = {
    name = "${username}";
    description = "Christoph";
    uid = 501;
    gid = 20;
    createHome = false;
    home = "/Users/${username}";
    isHidden = false;

    # NOTE: Not set if the user already exists on darwin, so use chsh for the root user
    shell = pkgs.fish;

    openssh.authorizedKeys.keys = [
      publicKeys.${username}.ssh
    ];

    # packages = with pkgs; [];
  };

  environment.shells = with pkgs; [pkgs.fish];

  environment.systemPackages = with pkgs; [
    alejandra
    neovim
    wget
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    monolisa
  ];

  programs = {
    fish.enable = true;

    nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep 3";
      flake = "/Users/${username}/NixFlake";
    };
  };

  systemmodules = {
    duti = {
      enable = true;
      associations = {
        "info.sioyek.sioyek" = [
          "com.adobe.pdf"
        ];
        "com.colliderli.iina" = [
          # Video
          "public.movie"
          "public.mpeg-4"
          "com.apple.quicktime-movie"
          "public.avi"
          ".mkv"
          ".webm"
          ".flv"
          ".m4v"
          ".ts"
          ".mov"
          ".mp4"
          # Audio
          "public.audio"
          "public.mp3"
          "public.mpeg-4-audio"
          "org.xiph.flac"
          ".flac"
          ".ogg"
          ".opus"
          ".wav"
          ".m4a"
          ".aac"
        ];
        # Example for code/text or RAW photos:
        # "com.google.antigravity" = [".nix" ".json" ".yaml" ".yml" ".toml" ".md"];
        # "io.github.CyberTimon.RapidRAW" = [".dng" ".nef"];
      };
    };
    jankyborders = {
      enable = true;
      blacklist = ["Raycast"];
    };
    paneru.enable = true;
    sketchybar.enable = true;
    sops-nix.enable = true;
  };

  sops = lib.mkIf (config.systemmodules.sops-nix.enable && config.systemmodules.sops-nix.useSharedSecrets) {
    # Used by the nix.conf template below
    secrets."nix-github-token" = {};

    # Write the nix user config file here so we have secrets access
    templates."nix.conf" = {
      owner = config.users.users.${username}.name;
      group = "staff";
      content = ''
        access-tokens = github.com=${config.sops.placeholder.nix-github-token}
      '';
    };
  };

  services = {
    skhd = {
      enable = true;
      skhdConfig = ''
        # Open Raycast on Cmd+Space and Left Option+A (mirrors Niri's Mod+A;
        # uses lalt so Right Option stays free for us-altgr-intl accents).
        cmd - space : /usr/bin/open -a Raycast
        ${config.systemmodules.paneru.modifier} - a : /usr/bin/open -a Raycast
      '';
    };
  };

  # Avoid spawning fish on every skhd hotkey press
  launchd.user.agents.skhd.serviceConfig.EnvironmentVariables.SHELL = "/bin/sh";

  nix-homebrew = {
    enable = true;
    enableRosetta = true;
    user = username;
    autoMigrate = true; # Adopt existing /opt/homebrew installation
  };

  homebrew = {
    enable = true;
    enableFishIntegration = true;

    # Homebrew itself is managed by nix-homebrew (read-only in /nix/store),
    # so disable git self-updates; update nix-homebrew via `nix flake update`.
    global.autoUpdate = false;

    onActivation = {
      autoUpdate = false;
      cleanup = "zap"; # Uninstall unlisted casks and associated files on rebuild
      upgrade = true;
    };

    # taps = [
    #   "homebrew-zathura/zathura"
    # ];

    brews = [
      "mas"
    ];

    casks = [
      "alt-tab"
      "antigravity"
      "discord"
      "iina"
      "nextcloud"
      "obsidian"
      "opencode-desktop"
      "protonvpn"
      "raycast"
      "signal"
      # "zathura"
      # "zathura-pdf-mupdf"
      "zotero"
    ];

    masApps = {
      "eduVPN" = 1317704208;
      # "Element X" = 1631335820;
      "Ground News" = 1324203419;
      "HACK" = 1464477788;
      "Home Assistant" = 1099568401;
      "KeePassium" = 1435127111;
      "LocalSend" = 1661733229;
      "Paperparrot" = 1663665267;
      # "Streamyfin" = 6593660679;
      "TechniCalc" = 1504965415;
      "TestFlight" = 899247664;
      "uBlock Origin Lite" = 6745342698;
      "Usage" = 1561788435;
      "WireGuard" = 1451685025;
    };
  };

  # Set Git commit hash for darwin-version.
  # system.configurationRevision = self.rev or self.dirtyRev or null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;
}
