{
  inputs,
  pkgs,
  lib,
  ...
}: {
  # Common nix daemon settings shared between NixOS and nix-darwin.
  # Darwin additionally needs nix.enable = true.
  mkCommonNixSettings = username: {
    enable = true;
    package = lib.mkDefault pkgs.nixVersions.stable;

    extraOptions = ''
      experimental-features = nix-command flakes pipe-operators
    '';

    settings = rec {
      trusted-users = ["root" username];
      auto-optimise-store = true;

      download-buffer-size = 524288000; # 500MB

      nix-path = [
        "nixpkgs=${inputs.nixpkgs.outPath}"
        "home-manager=${inputs.home-manager.outPath}"
      ];

      substituters = [
        "https://cache.nixos.org"
        "https://install.determinate.systems"
        "https://nix-community.cachix.org"
        "https://nix-gaming.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
      ];
    };

    gc = {
      automatic = false;
      options = "--delete-older-than 5d";
    };

    optimise = {
      automatic = true;
    };

    registry = lib.mapAttrs' (n: v: lib.nameValuePair n {flake = v;}) inputs;
  };

  mkNixosConfigWithHomeManagerModule = {
    system,
    mylib,
    hostname,
    username,
    publicKeys,
    extraModules ? [],
    headless ? false,
  }:
    lib.nixosSystem {
      inherit system;

      # Values in "specialArgs" are propagated to all system modules.
      specialArgs = {
        inherit inputs system hostname mylib username publicKeys headless;
      };

      modules = builtins.concatLists [
        [
          # Replace the default "pkgs" with my configured version
          # to allow installation of unfree software and my own overlays.
          {nixpkgs.pkgs = pkgs;}

          # Import the toplevel system configuration module.
          ../system

          # Host specific configuration
          ../system/${hostname}

          # Import all of my custom system modules
          ../system/systemmodules

          # Server-side service modules (Caddy, Authelia, …)
          ../system/services/nixos
        ]

        extraModules

        # HM is installed as a system module when using mkNixosConfigWithHomeManagerModule.
        [
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager = {
              # Values in "extraSpecialArgs" are propagated to all HM modules.
              extraSpecialArgs = {
                inherit inputs system hostname mylib username publicKeys headless;
              };

              # Use the "pkgs" from the system configuration.
              # This disables "nixpkgs.*" options in HM modules.
              useGlobalPkgs = true;

              # Packages in "users.${username}.packages" will be installed
              # to /etc/profiles instead of ~/.nix-profile.
              useUserPackages = true;

              users.${username}.imports = [
                # Import the user-specific HM toplevel module.
                # It will be merged with the main config (like all different modules).
                # Settings regarding a specific host (e.g. desktop or laptop)
                # should only be made in the host-specific config.
                ../home/${username}

                # Host specific configuration
                ../home/${username}/${hostname}
              ];

              sharedModules = [
                # Import all of my custom HM modules.
                # Putting them into sharedModules enables correct nixd completions.
                ../home/homemodules
              ];
            };
          }
        ]
      ];
    };

  mkDarwinConfigWithHomeManagerModule = {
    system,
    mylib,
    hostname,
    username,
    publicKeys,
    extraModules ? [],
    headless ? false,
  }:
    inputs.nix-darwin.lib.darwinSystem {
      inherit system;

      # Values in "specialArgs" are propagated to all system modules.
      specialArgs = {
        inherit inputs system hostname mylib username publicKeys headless;
      };

      modules = builtins.concatLists [
        [
          # Replace the default "pkgs" with my configured version
          # to allow installation of unfree software and my own overlays.
          {nixpkgs.pkgs = pkgs;}

          # Host specific configuration
          ../system/${hostname}

          # Import all of my custom system modules
          ../system/systemmodules/darwin.nix
        ]

        extraModules

        # HM is installed as a system module when using mkNixosConfigWithHomeManagerModule.
        [
          inputs.home-manager.darwinModules.home-manager
          {
            home-manager = {
              # Values in "extraSpecialArgs" are propagated to all HM modules.
              extraSpecialArgs = {
                inherit inputs system hostname mylib username publicKeys headless;
              };

              # Use the "pkgs" from the system configuration.
              # This disables "nixpkgs.*" options in HM modules.
              useGlobalPkgs = true;

              # Packages in "users.${username}.packages" will be installed
              # to /etc/profiles instead of ~/.nix-profile.
              useUserPackages = true;

              users.${username}.imports = [
                # Host specific configuration
                ../home/${username}/${hostname}
              ];

              sharedModules = [
                # Import all of my custom HM modules.
                # Putting them into sharedModules enables correct nixd completions.
                ../home/homemodules/darwin.nix
              ];
            };
          }
        ]
      ];
    };
}
