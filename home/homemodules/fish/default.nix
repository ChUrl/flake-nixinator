{
  config,
  lib,
  mylib,
  pkgs,
  username,
  hostname,
  headless,
  nixosConfig,
  osConfig ? null,
  ...
}: let
  inherit (config.homemodules) fish color;
in {
  options.homemodules.fish = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf fish.enable {
    # Generated completions survive a rebuild and the shell history location
    homemodules.impermanence.directories = [
      ".cache/fish/generated_completions"
      ".config/fish/completions"
      ".local/share/fish"
    ];

    home.packages =
      [pkgs.grc]
      ++ lib.optionals (pkgs.stdenv.hostPlatform.isLinux && !headless) [pkgs.libnotify];
    # https://github.com/catppuccin/fish/blob/main/themes/Catppuccin%20Mocha.theme
    # Applied via conf.d as global variables instead of `fish_config theme save`
    # so fish does not rewrite universal `fish_variables` on every shell start.
    home.file.".config/fish/conf.d/system-theme.fish".text = ''
      set -g fish_color_normal ${color.hex.text}
      set -g fish_color_command ${color.hex.blue}
      set -g fish_color_param ${color.hex.flamingo}
      set -g fish_color_keyword ${color.hex.red}
      set -g fish_color_quote ${color.hex.green}
      set -g fish_color_redirection ${color.hex.accentHl}
      set -g fish_color_end ${color.hex.peach}
      set -g fish_color_comment ${color.hex.overlay1}
      set -g fish_color_error ${color.hex.red}
      set -g fish_color_gray ${color.hex.overlay0}
      set -g fish_color_selection --background=${color.hex.surface0}
      set -g fish_color_search_match --background=${color.hex.surface0}
      set -g fish_color_option ${color.hex.green}
      set -g fish_color_operator ${color.hex.accentHl}
      set -g fish_color_escape ${color.hex.maroon}
      set -g fish_color_autosuggestion ${color.hex.overlay0}
      set -g fish_color_cancel ${color.hex.red}
      set -g fish_color_cwd ${color.hex.yellow}
      set -g fish_color_user ${color.hex.teal}
      set -g fish_color_host ${color.hex.blue}
      set -g fish_color_host_remote ${color.hex.green}
      set -g fish_color_status ${color.hex.red}
      set -g fish_pager_color_progress ${color.hex.overlay0}
      set -g fish_pager_color_prefix ${color.hex.accentHl}
      set -g fish_pager_color_completion ${color.hex.text}
      set -g fish_pager_color_description ${color.hex.overlay0}
    '';

    programs.fish = let
      # Only add " | bat" if bat is installed
      batify = command: command + (lib.optionalString config.programs.bat.enable " | bat");

      # Same as above but with args for bat
      batifyWithArgs = command: args: command + (lib.optionalString config.programs.bat.enable (" | bat " + args));

      # Match either exact derivation or pname so overridden packages (e.g.
      # ripgrep.override { withPCRE2 = true; }) still trigger abbreviations.
      hasHomePackage = package:
        lib.any (p:
          p == package
          || ((p.pname or null) != null && (p.pname or null) == (package.pname or null)))
        config.home.packages;

      # Only add fish abbr if package is installed
      abbrify = package: abbr: (lib.optionalAttrs (hasHomePackage package) abbr);
    in
      lib.mkMerge [
        # Darwin exclusive config
        (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
          shellInit = ''
            set fish_greeting

            set --global --export HOMEBREW_PREFIX "/opt/homebrew"
            set --global --export HOMEBREW_CELLAR "/opt/homebrew/Cellar"
            set --global --export HOMEBREW_REPOSITORY "/opt/homebrew"
            fish_add_path --global --move --path "/opt/homebrew/bin" "/opt/homebrew/sbin"
            if test -n "$MANPATH[1]"; set --global --export MANPATH ''' $MANPATH; end;
            if not contains "/opt/homebrew/share/info" $INFOPATH; set --global --export INFOPATH "/opt/homebrew/share/info" $INFOPATH; end;
          '';

          shellAbbrs = lib.mkMerge [
            {
              rebuild =
                if (osConfig.programs.nh.enable or false)
                then "nh darwin switch"
                else "sudo darwin-rebuild switch --flake .#${hostname}";
            }

            (abbrify pkgs.nix-search-tv {search = "nix-search-tv print --indexes 'darwin,home-manager,nixpkgs,nur' | fzf --preview 'nix-search-tv preview {}' --scheme history";})
          ];
        })

        # Linux exclusive config
        (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
          generateCompletions = nixosConfig.programs.fish.generateCompletions;

          # TODO: There's a bug with the direnv mechanism:
          #       - When leaving an env, it unloads (good)
          #       - When entering another env, it loads (good)
          #       - When leaving this one, it doesn't unload (bad)
          #       - When entering leaving it again, it works...
          #       This only happens sometimes, is there a race condition?
          shellInit = ''
            set fish_greeting
            fish_vi_key_bindings

            # Because we can't source that in a project flake's shellHook (is POSIX), source it here
            function __project_shell_reload --on-variable INIT_PROJECT_SHELL
                # Leaving the environment
                if not set -q INIT_PROJECT_SHELL; or test -z "$INIT_PROJECT_SHELL"
                    if test -n "$__last_unload_project_shell"; and test -f "$__last_unload_project_shell"
                        source "$__last_unload_project_shell"
                    end
                    set -e __last_init_project_shell
                    set -e __last_unload_project_shell
                    return
                end

                # Entering or switching environments
                if test "$INIT_PROJECT_SHELL" != "$__last_init_project_shell"
                    # Cleanup the previous environment
                    if test -n "$__last_unload_project_shell"; and test -f "$__last_unload_project_shell"
                        source "$__last_unload_project_shell"
                    end

                    # Store into variables to persist until next environment switch in the same shell
                    set -g __last_init_project_shell "$INIT_PROJECT_SHELL"
                    if set -q UNLOAD_PROJECT_SHELL; and test -f "$UNLOAD_PROJECT_SHELL"
                        set -g __last_unload_project_shell "$UNLOAD_PROJECT_SHELL"
                    else
                        set -e __last_unload_project_shell
                    end

                    # Source the new environment
                    if test -f "$INIT_PROJECT_SHELL"
                        source "$INIT_PROJECT_SHELL"
                    end
                end
            end
          '';

          shellAbbrs = lib.mkMerge [
            # Abbrs that are always available are defined here.
            {
              # Tools
              blk = batify "lsblk -o NAME,LABEL,PARTLABEL,FSTYPE,SIZE,FSUSE%,MOUNTPOINT";
              blkids = batify "lsblk -o NAME,LABEL,FSTYPE,SIZE,PARTLABEL,MODEL,ID,UUID";

              ghidra = "_JAVA_AWT_WM_NONREPARENTING=1 ghidra"; # env var for wayland
            }

            (abbrify pkgs.nix-search-tv {search = "nix-search-tv print --indexes 'nixos,home-manager,nixpkgs,nur' | fzf --preview 'nix-search-tv preview {}' --scheme history";})

            (abbrify pkgs.ranger {r = "ranger --choosedir=$HOME/.rangerdir; set LASTDIR (cat $HOME/.rangerdir); cd $LASTDIR";})

            (lib.optionalAttrs config.homemodules.rmpc.enable {r = "rmpc";})
          ];
        })

        # Common config
        {
          enable = true;

          shellAbbrs = lib.mkMerge [
            {
              # Shell
              c = "clear";
              q = "exit";
              mkdir = "mkdir -p"; # also create parents (-p)
              watch = "watch -d -c -n 0.5";
              sy = "sudo yazi";
              cd = "z"; # zoxide for quickjump to previously visited locations
              cdd = "zi";
              b = "z -"; # jump to previous dir

              # Fish
              h = batifyWithArgs "history" "-l fish"; # -l fish sets syntax highlighting to fish
              abbrs = batifyWithArgs "abbr" "-l fish";

              # Nix
              nd = "nix develop";
              nb = "nix build -L";
              ns = "nix shell nixpkgs#";
              nr = "nix run";
              nps = "nps -e";

              # Systemctl
              st = "sudo systemctl-tui";
              sf = "systemctl --failed";
            }

            # Abbrs only available if package is installed
            (abbrify pkgs.rsync rec {
              rsync = "rsync -ahv --inplace --partial --info=progress2";
              copy = rsync;
            })

            (abbrify pkgs.duf {
              disks = "duf --hide-mp '/var/*,/etc/*,/usr/*,${config.home.homeDirectory}/.*' -width 120";
              alldisks = "duf";
            })

            (abbrify pkgs.ripgrep {
              rg = "rg --trim --pretty";
              # grep = rg;
            })

            (abbrify pkgs.eza {
              ls = "eza --color=always --group-directories-first -F --git --icons=always --octal-permissions";
              lsl = "eza --color=always --group-directories-first -F --git --icons=always --octal-permissions -l";
              lsa = "eza --color=always --group-directories-first -F --git --icons=always --octal-permissions -l -a";
              tre = "eza --color=always --group-directories-first -F --git --icons=always --octal-permissions -T -L 2";
            })

            (abbrify pkgs.fd {find = "fd";})

            (abbrify pkgs.fzf {fuzzy = "fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}'";})

            (abbrify pkgs.gdu {
              # du = "gdu";
              storage = "gdu";
            })

            (abbrify pkgs.git {
              gs = "git status";
              gd = "git diff --output-indicator-new=' ' --output-indicator-old=' '";
              gl = "git log --all --graph --pretty=format:'%C(magenta)%h %C(white) %an  %ar%C(auto)  %D%n%s%n'";
              ga = "git add";
              gap = "git add --patch";
              gc = "git commit --verbose";
              gcm = "git commit -m";
              gcl = "git clone";
            })

            (lib.optionalAttrs (config.homemodules.kitty.enable && fish.kittySshAbbr) {
              ssh = "kitty +kitten ssh";
            })

            (abbrify pkgs.lazygit {lg = "lazygit";})
          ];

          interactiveShellInit = lib.mkIf (!headless) ''
            set -g __done_min_cmd_duration 10000
            set -g __done_exclude '^git (?!push|pull|fetch|clone)' '^nvim' '^hx' '^yazi' '^btop' '^htop' '^rmpc' '^lazygit' '^lg' '^tmux' '^ssh' '^man' '^less' '^bat' '^watch' '^systemctl-tui' '^lazyjournal'
          '';

          plugins =
            [
              {
                name = "autopair";
                inherit (pkgs.fishPlugins.autopair) src;
              }
              {
                name = "sponge";
                inherit (pkgs.fishPlugins.sponge) src;
              }
              {
                name = "grc";
                inherit (pkgs.fishPlugins.grc) src;
              }
            ]
            ++ lib.optionals (!headless) [
              {
                name = "done";
                inherit (pkgs.fishPlugins.done) src;
              }
            ];
        }
      ];

    programs.carapace = {
      enable = !config.homemodules.packages.minimal;
      enableFishIntegration = true;
      environment.CARAPACE_BRIDGES = "fish,bash";
    };

    programs.nix-your-shell = {
      enable = true;
      enableFishIntegration = true;
      nix-output-monitor.enable = !config.homemodules.packages.minimal;
    };

    programs.starship = {
      enable = true;
      enableFishIntegration = config.homemodules.fish.enable;
      settings = {
        # Other config here
        format = "$all"; # Remove this line to disable the default prompt format
        palette = "system-theme";

        # https://github.com/catppuccin/starship/blob/main/themes/mocha.toml
        palettes."system-theme" = {
          rosewater = color.hexS.rosewater;
          flamingo = color.hexS.flamingo;
          pink = color.hexS.accentHl;
          mauve = color.hexS.accent;
          red = color.hexS.red;
          maroon = color.hexS.maroon;
          peach = color.hexS.peach;
          yellow = color.hexS.yellow;
          green = color.hexS.green;
          teal = color.hexS.teal;
          sky = color.hexS.sky;
          sapphire = color.hexS.sapphire;
          blue = color.hexS.blue;
          lavender = color.hexS.lavender;
          text = color.hexS.text;
          subtext1 = color.hexS.subtext1;
          subtext0 = color.hexS.subtext0;
          overlay2 = color.hexS.overlay2;
          overlay1 = color.hexS.overlay1;
          overlay0 = color.hexS.overlay0;
          surface2 = color.hexS.surface2;
          surface1 = color.hexS.surface1;
          surface0 = color.hexS.surface0;
          base = color.hexS.accentText;
          mantle = color.hexS.mantle;
          crust = color.hexS.crust;
        };
      };
    };
  };
}
