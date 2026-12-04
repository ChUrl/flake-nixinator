{
  pkgs,
  osConfig,
  config,
  lib,
  mylib,
  username,
  publicKeys,
  inputs,
  ...
}: {
  config = {
    paths = {
      nixflake = lib.mkDefault "${config.home.homeDirectory}/NixFlake";
      dotfiles = lib.mkDefault "${config.paths.nixflake}/config";
    };

    homemodules = {
      # Needed for ~/.ssh/id_ed25519 below (installed by the system sops module)
      sops.secrets =
        lib.optionals
        (osConfig.systemmodules.sops-nix.enable && osConfig.systemmodules.sops-nix.useSharedSecrets)
        ["ssh-private-key"];

      color = {
        scheme = "catppuccin-mocha";
        accent = "mauve";
        accentHl = "pink";
        accentDim = "lavender";
        accentText = "base";

        font = "MonoLisa Alt Script";
      };

      agentic = {
        enable = true;
        desktop.enable = false; # Antigravity & OpenCode Desktop are installed via Homebrew casks
      };

      docs = {
        enable = true;
        inkscape.enable = false; # Heavy GTK build on Darwin; use Homebrew cask if needed
        obsidianVaultPath = "Nextcloud/Notes/Obsidian/Chriphost";
      };

      neovim.vimtexPdfViewer = "sioyek";
      packages.enable = true;
      sioyek.enable = true;
      terminal.enable = true;
      zathura.enable = true;
    };

    home = {
      inherit username;

      homeDirectory = "/Users/${config.home.username}";
      enableNixpkgsReleaseCheck = true;

      sessionVariables = {
        LANG = "en_US.UTF-8";
        EDITOR = "nvim";
        MANPAGER = "nvim +Man!";
        TERMINAL = "kitty";
      };

      file = lib.mkMerge [
        {
          "Library/Keyboard Layouts/us-altgr-intl.keylayout".source = ./us-altgr-intl.keylayout;
          ".secrets/age/age.pub".text = "${publicKeys.${username}.age}";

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
        (lib.mkIf (osConfig.systemmodules.sops-nix.enable && osConfig.systemmodules.sops-nix.useSharedSecrets) {
          ".ssh/id_ed25519".source =
            config.lib.file.mkOutOfStoreSymlink
            osConfig.sops.secrets.ssh-private-key.path;

          ".ssh/id_ed25519.pub".text = "${publicKeys.${username}.ssh}";

          ".config/nix/nix.conf".source =
            config.lib.file.mkOutOfStoreSymlink
            osConfig.sops.templates."nix.conf".path;
        })
        (lib.mkIf config.homemodules.git.enable {
          ".ssh/allowed_signers".text = "* ${publicKeys.${username}.ssh}";
        })
        (lib.mkIf config.programs.navi.enable {
          ".local/share/navi/cheats/christoph.cheat".source =
            config.lib.file.mkOutOfStoreSymlink "${config.paths.dotfiles}/navi/christoph.cheat";
        })
      ];

      packages = with pkgs; [
        feishin
        rapidraw
      ];

      stateVersion = "26.11";
    };

    programs = {
      nix-index = {
        enable = true;
        enableFishIntegration = config.homemodules.fish.enable;
      };
    };

    services = {};
  };
}
