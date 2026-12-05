{
  description = "ChUrl's NixOS config using Flakes";

  # This config is a Flake.
  # It depends on "inputs" that are passed as arguments to the "outputs" function.
  # The inputs' git revisions get locked in the flake.lock file, making the outputs deterministic.
  inputs = {
    # Just for shell.nix
    # devshell.url = "github:numtide/devshell";
    # devshell.inputs.nixpkgs.follows = "nixpkgs";

    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # hardware.url = "github:nixos/nixos-hardware";
    # hardware.inputs.nixpkgs.follows = "nixpkgs";

    # Determinate Nix (lazy trees, parallel eval, determinate-nixd)
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

    # Darwin
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Declarative Homebrew bootstrap on macOS
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Paneru (macOS Niri-inspired scrolling WM)
    paneru = {
      url = "github:karinushka/paneru";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nix-darwin.follows = "nix-darwin";
    };

    # NixOS as a WSL2 distribution
    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    # NOTE: Update this after May and November
    # nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";

    # Home Manager
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Disk partitioning
    disko.url = "github:nix-community/disko/latest";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # Opt-in state
    impermanence.url = "github:nix-community/impermanence";
    impermanence.inputs.nixpkgs.follows = "nixpkgs";
    impermanence.inputs.home-manager.follows = "home-manager";

    # Manage secrets with sops
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # Secure boot
    lanzaboote.url = "github:nix-community/lanzaboote/v1.1.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    bootvine.url = "git+https://codeberg.org/wvhulle/bootvine";
    bootvine.inputs.nixpkgs.follows = "nixpkgs";

    # Nix User Repository (e.g. Firefox addons)
    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs";

    # Nix Package Search - nps
    nps.url = "github:OleMussmann/nps";
    nps.inputs.nixpkgs.follows = "nixpkgs";

    # Prebuilt nix-index database + comma
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # Nix Gaming
    nix-gaming.url = "github:fufexan/nix-gaming";
    nix-gaming.inputs.nixpkgs.follows = "nixpkgs";

    # Run unpatched binaries on NixOS
    nix-alien.url = "github:thiagokokada/nix-alien";
    # Don't follow nixpkgs:
    # https://github.com/thiagokokada/nix-alien#user-content-nixos-installation-with-flakes
    # nix-alien.inputs.nixpkgs.follows = "nixpkgs";

    # Niri
    # niri.url = "github:sodiboo/niri-flake";
    niri.url = "github:epireyn/niri-flake"; # NOTE: Updated fork of sodiboo's
    niri.inputs.nixpkgs.follows = "nixpkgs";

    # Hyprland
    # hyprland.url = "github:hyprwm/Hyprland";
    # hyprland.inputs.nixpkgs.follows = "nixpkgs";
    # hyprland-plugins.url = "github:hyprwm/hyprland-plugins";
    # hyprland-plugins.inputs.hyprland.follows = "hyprland";

    # Walker
    elephant.url = "github:abenz1267/elephant";
    elephant.inputs.nixpkgs.follows = "nixpkgs";
    walker.url = "github:abenz1267/walker";
    walker.inputs.nixpkgs.follows = "nixpkgs";
    walker.inputs.elephant.follows = "elephant";

    # NeoVim <3
    nixvim.url = "github:nix-community/nixvim";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";

    # Emacs nightly
    # emacs-overlay.url = "github:nix-community/emacs-overlay";
    # emacs-overlay.inputs.nixpkgs.follows = "nixpkgs";

    # Firefox theme
    textfox.url = "github:adriankarlen/textfox";
    textfox.inputs.nixpkgs.follows = "nixpkgs";

    # Declarative Flatpak
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    # nix-flatpak.inputs.nixpkgs.follows = "nixpkgs"; # nix-flatpak doesn't have this

    # Instant Direnv (load environment in background)
    # direnv-instant.url = "github:Mic92/direnv-instant";
    # direnv-instant.inputs.nixpkgs.follows = "nixpkgs";

    # Realtime audio
    # musnix.url = "github:musnix/musnix";
    # musnix.inputs.nixpkgs.follows = "nixpkgs";

    # Unofficial
    # claude-desktop.url = "github:aaddrick/claude-desktop-debian";
    # claude-desktop.inputs.nixpkgs.follows = "nixpkgs";
    # codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";
    # codex-desktop-linux.inputs.nixpkgs.follows = "nixpkgs";
    antigravity-nix.url = "github:jacopone/antigravity-nix";
    antigravity-nix.inputs.nixpkgs.follows = "nixpkgs";

    # stylix.url = "github:nix-community/stylix";
    # stylix.inputs.nixpkgs.follows = "nixpkgs";

    # HyTale
    hytale-launcher.url = "github:JPyke3/hytale-launcher-nix";
    hytale-launcher.inputs.nixpkgs.follows = "nixpkgs";

    masssprings.url = "git+https://gitea.vps.chriphost.gay/christoph/cpp-masssprings";
    masssprings.inputs.nixpkgs.follows = "nixpkgs";
  };

  # Outputs is a function that takes the inputs as arguments. To handle extra
  # arguments we use the @ inputs pattern. It gives the name "inputs" to
  # the ... ellipses.
  outputs = {nixpkgs, ...} @ inputs: let
    # Our configuration is buildable on the following system/platform. Configs
    # can support more than a single system simultaneously, e.g. NixOS (linux)
    # and MacOS (darwin) or Arm.
    system = "x86_64-linux";
    darwinSystem = "aarch64-darwin";

    # Maintain additional stable pkgs. This is supposed to provide a backup
    # for packages in case they stop building on the unstable branch. It should
    # otherwise not be mixed with this configuration, so don't even pass it to
    # the modules. Stays generic (unoptimised) on purpose.
    # pkgs-stable = import inputs.nixpkgs-stable {
    #   inherit system;
    #   config.allowUnfree = true;
    #   config.allowUnfreePredicate = pkg: true;
    # };

    # Overlays define changes in the nixpkgs package set. Final is nixpkgs with
    # the overlay applied, prev is nixpkgs before applying the overlay:
    # final: prev: {
    #   firefox = prev.firefox.override { ... };
    #   myBrowser = final.firefox;
    # }
    overlays = [
      inputs.nur.overlays.default
      inputs.niri.overlays.niri
      (import ./overlays {inherit inputs nixpkgs;})
    ];

    # The single place where a nixpkgs instance is created.
    # "args" is either { inherit system; } or { localSystem = { ... }; }.
    # Never pass both: nixpkgs asserts on that (pkgs/top-level/impure.nix).
    mkPkgs = args:
      import nixpkgs ({
          config.allowUnfree = true;
          inherit overlays;
        }
        // args);

    # Generic package set: runs on any CPU of the default system.
    pkgs = mkPkgs {inherit system;};

    # CPU-specific tuning, per host. Hosts listed here get architecture-specific
    # builds; everybody else uses the generic "pkgs". Requires the matching
    # "gccarch-..." entry in nix.settings.system-features
    # (see system/nixinator/default.nix).
    # NOTE: No binary cache -> full system is compiled from scratch!
    hostPlatforms = {
      # nixinator = {
      #   gcc.arch = "znver4";
      #   gcc.tune = "znver4";
      # };
    };

    # Returns the generic "pkgs" for hosts on the default system without tuning.
    mkHostPkgs = hostSystem: hostname:
      if hostPlatforms ? ${hostname}
      then mkPkgs {localSystem = {system = hostSystem;} // hostPlatforms.${hostname};}
      else if hostSystem == system
      then pkgs
      else mkPkgs {system = hostSystem;};

    darwinPkgs = import nixpkgs {
      system = darwinSystem;
      config.allowUnfree = true;
      overlays = [
        (import ./overlays {inherit inputs nixpkgs;})
      ];
    };

    # My own library functions are imported here. They are made available to the
    # system and HM configs by inheriting mylib. It has to be created per-host
    # so the host-specific pkgs are used.
    mkMylib = pkgs:
      import ./lib {
        # Equal to "inputs = inputs;" and "pkgs = pkgs;".
        inherit inputs pkgs;
        # Equal to "lib = nixpkgs.lib;".
        # This is required because mylib also uses the default nixpkgs lib.
        inherit (nixpkgs) lib;
      };

    darwinMylib = mkMylib darwinPkgs;

    # NOTE: Keep public keys here so they're easy to rotate
    publicKeys.christoph = {
      # /home/christoph/.ssh/id_ed25519.pub
      ssh = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJAoJac+GdGtzblCMA0lBfMdSR6aQ4YyovrNglCFGIny christoph.urlacher@protonmail.com";

      # /home/christoph/.secrets/age/age.pub
      age = "age14ph8vrj657e7s35d60xehzuq46t9zd6pzcm6pw4jragzrvf6xs9s77usnm";
    };

    # Extra NixOS system modules for all hosts.
    # HM modules are passed through home/modules/default.nix instead.
    commonModules = [
      inputs.determinate.nixosModules.default
      inputs.sops-nix.nixosModules.sops
      inputs.impermanence.nixosModules.impermanence
      inputs.lanzaboote.nixosModules.lanzaboote
      inputs.bootvine.nixosModules.default

      # We need the niri module also on the headless hosts
      # so nix can parse the config (although it is disabled...)
      inputs.niri.nixosModules.niri # This also imports the HM module
    ];
  in {
    # Usage: sudo darwin-rebuild switch --flake .#darwinix
    darwinConfigurations = {
      darwinix = darwinMylib.nixos.mkDarwinConfigWithHomeManagerModule {
        inherit publicKeys;

        system = darwinSystem;
        mylib = darwinMylib;
        hostname = "darwinix";
        username = "christoph";
        headless = false;
        extraModules = [
          inputs.sops-nix.darwinModules.sops
          inputs.paneru.darwinModules.paneru
          inputs.nix-homebrew.darwinModules.nix-homebrew
        ];
      };
    };

    # Usage: sudo nixos-rebuild switch --flake .#<hostname>
    nixosConfigurations = let
      mkHost = {
        hostname,
        headless,
        hostSystem ? system,
        extraModules ? [],
      }: let
        hostMylib = mkMylib (mkHostPkgs hostSystem hostname);
      in
        hostMylib.nixos.mkNixosConfigWithHomeManagerModule {
          inherit publicKeys hostname headless;
          system = hostSystem;
          mylib = hostMylib;
          username = "christoph";
          extraModules = extraModules ++ commonModules;
        };
    in {
      nixinator = mkHost {
        hostname = "nixinator";
        headless = false;
        extraModules = [
          inputs.disko.nixosModules.disko
          inputs.nix-gaming.nixosModules.platformOptimizations
          # inputs.codex-desktop-linux.nixosModules.default
        ];
      };

      nixtop = mkHost {
        hostname = "nixtop";
        headless = false;
      };

      servenix = mkHost {
        hostname = "servenix";
        headless = true;
      };

      thinknix = mkHost {
        hostname = "thinknix";
        headless = true;
      };

      vps = mkHost {
        hostname = "vps";
        headless = true;
        extraModules = [
          inputs.disko.nixosModules.disko
        ];
      };

      # NixOS running as a WSL2 distribution, see system/wslix.
      wslix = mkHost {
        hostname = "wslix";
        headless = true;
        extraModules = [
          inputs.nixos-wsl.nixosModules.default
        ];
      };

      # NixOS running as a WSL2 distribution on the work machine, see system/wslren.
      wslren = mkHost {
        hostname = "wslren";
        headless = true;
        extraModules = [
          inputs.nixos-wsl.nixosModules.default
        ];
      };
    };

    # Custom derivations (derivations/default.nix), taken from the same `pkgs`
    # as the systems so store paths match installed packages.
    packages.${system} = builtins.mapAttrs (name: _: pkgs.${name}) (import ./derivations {inherit pkgs;});
  };
}
