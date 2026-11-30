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

    # TODO:
    defaults = {
      # dock = {};

      trackpad = {
        ActuateDetents = true; # Haptic feedback
        ActuationStrength = 1;
        Clicking = true; # Tap to click
        Dragging = true; # Double tap to drag
        TrackpadRightClick = true;
        TrackpadPinch = true;
      };
    };

    keyboard = {
      enableKeyMapping = true;
      swapLeftCtrlAndFn = false;
      swapLeftCommandAndLeftAlt = false;
    };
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
  };

  services = {
    # For another time maybe
    # sketchybar = {};
    # skhd = {};
    # yabai = {};
  };

  # NOTE: Not installed automatically
  homebrew = {
    enable = true;
    enableFishIntegration = true;

    onActivation = {
      autoUpdate = true;
      cleanup = "zap"; # Uninstall unlisted casks and associated files on rebuild
      upgrade = true;
    };

    # taps = [
    #   "homebrew-zathura/zathura"
    # ];

    brews = [];

    casks = [
      "alt-tab"
      "discord"
      "iina"
      "nextcloud"
      "obsidian"
      "protonvpn"
      "signal"
      # "zathura"
      # "zathura-pdf-mupdf"
      "zotero"
      "opencode-desktop"
    ];
  };

  # Set Git commit hash for darwin-version.
  # system.configurationRevision = self.rev or self.dirtyRev or null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;
}
