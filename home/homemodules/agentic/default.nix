{
  inputs,
  config,
  osConfig,
  lib,
  mylib,
  pkgs,
  system,
  headless,
  username,
  hostname,
  ...
}: let
  inherit (config.homemodules) agentic;
  hasSharedSops = (osConfig.systemmodules.sops-nix.enable or false) && (osConfig.systemmodules.sops-nix.useSharedSecrets or false);
  flakeExpr = "(builtins.getFlake \"${config.paths.nixflake}\")";
  hostCfgExpr =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${flakeExpr}.darwinConfigurations.\"${hostname}\""
    else "${flakeExpr}.nixosConfigurations.\"${hostname}\"";

  # ZotLit Template Workbench skill (https://github.com/aidenlx/zotlit).
  # The repository is ~92 MB, so only the skill directory is checked out.
  zotlit = pkgs.fetchgit {
    url = "https://github.com/aidenlx/zotlit";
    rev = "91ced87644a526ea18d2a3da274a369d944e62c0";
    sparseCheckout = ["skills/zotlit-template"];
    fetchSubmodules = false; # Submodules are unrelated to the skill
    hash = "sha256-48c1bv4IwFQUyyAsLserz37e3z02GsrV/qPcUHOivb0=";
  };

  # Jane Street agent skills (https://github.com/janestreet/agent_skills).
  janestreetSkills = pkgs.fetchFromGitHub {
    owner = "janestreet";
    repo = "agent_skills";
    rev = "45a7e47ad18b692e0df94df5619bc38b482f3d51";
    hash = "sha256-Pqx/s/QdyNF63jaYKomoSoYDZM/Sdl5+7g05GesJRSw=";
  };

  # Shared skills applied to OpenCode, Claude Code, and Antigravity (CLI + App/IDE).
  skills =
    {
      socratic-tutor = "${janestreetSkills}/socratic-tutor";
      zotlit-template = "${zotlit}/skills/zotlit-template";
    }
    // agentic.skills;

  normalizeSkill = name: source:
    pkgs.runCommandLocal "antigravity-skill-${lib.strings.sanitizeDerivationName name}" {} ''
      source=${lib.escapeShellArg (toString source)}
      if [[ -d "$source" ]]; then
        ln -s "$source" "$out"
      elif [[ -f "$source" ]]; then
        mkdir "$out"
        ln -s "$source" "$out/SKILL.md"
      else
        echo "Antigravity skill source must be a file or directory: $source" >&2
        exit 1
      fi
    '';

  # programs.antigravity-cli.skills writes to ~/.gemini/antigravity-cli/skills,
  # while Antigravity App / IDE discovers global skills under ~/.gemini/config/skills.
  antigravityConfigSkillFiles =
    lib.mapAttrs' (
      name: source:
        if lib.isPath source && lib.pathIsDirectory source
        then
          lib.nameValuePair ".gemini/config/skills/${name}" {
            inherit source;
            recursive = true;
          }
        else if lib.hm.strings.isPathLike source && !lib.isPath source
        then
          lib.nameValuePair ".gemini/config/skills/${name}" {
            source = normalizeSkill name source;
            recursive = true;
          }
        else
          lib.nameValuePair ".gemini/config/skills/${name}/SKILL.md" (
            if lib.hm.strings.isPathLike source
            then {inherit source;}
            else {text = source;}
          )
    )
    skills;
in {
  options.homemodules.agentic = import ./options.nix {inherit lib mylib headless;};

  config = lib.mkIf agentic.enable {
    # opencode/claude/codex write their config, cache and state here
    homemodules.impermanence.directories =
      [
        ".cache/opencode"
        ".cache/uv" # uvx MCP servers
        ".claude"
        ".config/opencode"
        ".gemini"
        ".local/share/opencode"
        ".local/state/opencode"
        ".npm" # npx MCP servers
        ".opencode"
        ".opencode-mem"
      ]
      ++ (lib.optionals agentic.desktop.enable [
        ".antigravity-ide"
        ".config/Antigravity"
        ".config/LM Studio"
        ".config/ai.opencode.desktop"
        ".lmstudio"
      ]);

    # API keys used by the MCP servers below
    homemodules.sops.secrets = lib.optionals (agentic.mcp.enable && hasSharedSops) (
      (lib.optional agentic.mcp.context7 "context7-api-key")
      ++ (lib.optional agentic.mcp.obsidian "obsidian-rest-api-key")
    );

    home.file =
      antigravityConfigSkillFiles
      // {
        ".gemini/config/GEMINI.md".text = ''
          - You should use swear words to emphasize your points or frustrations
          - You should hold me (the user) accountable
          - You should hold your ground if I (the user) am frustrated (but wrong) or mean
        '';
      };

    home.packages = lib.optionals agentic.desktop.enable (with pkgs; [
      # claude-desktop
      # Base App
      (inputs.antigravity-nix.packages.${system}.default.override {
        useFHS = false;
        browserPkg = pkgs.chromium;
      })
      # IDE
      (inputs.antigravity-nix.packages.${system}.google-antigravity-ide.override {
        useFHS = false;
        browserPkg = pkgs.chromium;
      })
      lmstudio # TODO: Ollama
      opencode-desktop
    ]);

    programs = {
      # Shared MCP servers. Every agent tool (antigravity, claude-code, opencode, zed, ...)
      # picks these up through its "enableMcpIntegration" option.
      mcp = {
        enable = agentic.mcp.enable;

        servers = lib.mkMerge [
          (lib.mkIf (agentic.mcp.context7 && hasSharedSops) {
            context7 = {
              command = "npx";
              args = ["-y" "@upstash/context7-mcp"];
              env = {
                CONTEXT7_API_KEY.file = osConfig.sops.secrets.context7-api-key.path;
              };
            };
          })
          (lib.mkIf agentic.mcp.nixos {
            nixos = {
              command = "uvx";
              args = ["mcp-nixos"];
            };
          })
          (lib.mkIf (agentic.mcp.obsidian && hasSharedSops) {
            obsidian = {
              command = "uvx";
              args = ["mcp-obsidian"];
              env = {
                OBSIDIAN_API_KEY.file = osConfig.sops.secrets.obsidian-rest-api-key.path;
                OBSIDIAN_HOST = "127.0.0.1";
                OBSIDIAN_PORT = toString mylib.ports.nixinator.obsidianRest;
              };
            };
          })
          (lib.mkIf agentic.mcp.sdrangel {
            sdrangel = {
              url = "http://127.0.0.1:${toString mylib.ports.nixinator.sdrangelMcp}/mcp";
            };
          })
          (lib.mkIf agentic.mcp.svelte {
            svelte = {
              # claude mcp add -t stdio -s [scope] svelte -- npx -y @sveltejs/mcp
              command = "npx";
              args = ["-y" "@sveltejs/mcp"];
              type = "stdio";
            };
          })
          (lib.mkIf agentic.mcp.shadcn {
            shadcn = {
              # npx shadcn@latest mcp init --client claude
              command = "npx";
              args = ["-y" "shadcn@latest" "mcp"];
            };
          })
          (lib.mkIf agentic.mcp.zotero {
            zotero = {
              command = "uvx";
              args = ["zotero-mcp-server"];
            };
          })
        ];
      };

      antigravity-cli = {
        enable = true;
        package = inputs.antigravity-nix.packages.${system}.google-antigravity-cli;
        enableMcpIntegration = true;
        mutableSettings = false;
        inherit skills;
      };

      claude-code = {
        enable = true;
        enableMcpIntegration = true;
        inherit skills;
      };

      # codexDesktopLinux = {
      #   enable = true;
      #   linuxFeatures = [
      #     "frameless-titlebar"
      #     "global-dictation"
      #     "read-aloud"
      #     "tray-usage"
      #     "ui-tweaks"
      #   ];
      # };

      opencode = {
        enable = true;
        enableMcpIntegration = true;
        mutableSettings = false;
        extraPackages = agentic.extraPackages;

        # Writes opencode.json
        settings = {
          plugin = [
            # "@tarquinen/opencode-dcp@3.2.0" # auto compacting # NOTE: Doesn't work with v2.0
            # "opencode-mem@2.33.0"
            # "@slkiser/opencode-quota@5.0.3"
            # "opencode-lmstudio@0.3.1"
            "opencode-claude-auth@latest" # https://github.com/griffinmartin/opencode-claude-auth
          ];

          attachment = {
            image = {
              auto_resize = true;
              max_width = 2000;
              max_height = 2000;
              max_base64_bytes = 5242880;
            };
          };
          autoupdate = false;
          compaction = {
            auto = true;
            prune = true;
            reserved = 10000;
          };
          default_agent = "plan";
          enabled_providers = [
            "opencode"
            "opencode-go"
            "anthropic"
            "openai"
            "lmstudio"
          ];
          formatter = {
            nixfmt = {
              disabled = true;
            };
            alejandra = {
              command = ["alejandra" "$FILE"];
              extensions = [".nix"];
            };
            perltidy = {
              command = ["perltidy" "$FILE"];
              extensions = [".pl"];
            };
          };
          lsp = {
            nixd = {
              command = ["nixd"];
              extensions = [".nix"];
              initialization = {
                preferences = {
                  nixd = {
                    nixpkgs = {expr = "import ${flakeExpr}.inputs.nixpkgs { }";};
                    options = {
                      nixos = {expr = "${hostCfgExpr}.options";};
                      home-manager = {expr = "${hostCfgExpr}.options.home-manager.users.type.getSubOptions []";};
                    };
                  };
                };
              };
            };
            perlnavigator = {
              command = ["perlnavigator"];
              extensions = [".pl"];
              initialization = {
                preferences = {};
              };
            };
            # perlpls = {
            #   command = ["pls"];
            #   extensions = [".pl"];
            #   initialization = {
            #     preferences = {
            #       perl = {
            #         perlcritic = {enabled = false;};
            #         syntax = {enabled = true;};
            #       };
            #     };
            #   };
            # };
            r-language-server = {
              command = ["R" "--no-echo" "-e" "languageserver::run()"];
              extensions = [".r" ".rmd" ".quarto"];
            };
          };
          permission = {
            "*" = "ask";
            "bash" = {
              "*" = "ask";
              "awk *" = "ask"; # Can modify files
              "basename *" = "allow";
              "cmp *" = "allow";
              "cut *" = "allow";
              "df *" = "allow";
              "dirname *" = "allow";
              "du *" = "allow";
              "echo *" = "allow";
              "fd *" = "ask"; # Can execute commands
              "file *" = "allow";
              "find *" = "ask"; # Can execute commands
              "grep *" = "allow";
              "head *" = "allow";
              "ls *" = "allow";
              "nl *" = "allow";
              "od *" = "allow";
              "pwd *" = "allow";
              "readlink *" = "allow";
              "rg *" = "ask"; # Can execute commands
              "sed *" = "ask"; # Can modify files
              "sha256sum *" = "allow";
              "sha512sum *" = "allow";
              "sort *" = "ask"; # Can modify files
              "stat *" = "allow";
              "tail *" = "allow";
              "test *" = "allow";
              "tr *" = "allow";
              "uniq *" = "ask"; # Can modify files
              "wc *" = "allow";
              "which *" = "allow";
              "xargs *" = "ask"; # Can modify files

              "cat *.env" = "deny";
              "cat *.env.*" = "deny";
              "cat *.env.example" = "allow";
              "printenv *" = "deny";
              "env *" = "deny";

              "nix eval *" = "allow";
              "nix flake metadata *" = "allow";
              "nix flake show *" = "allow";
              "nix path-info *" = "allow";
              "nix why-depends *" = "allow";
              "nix derivation show *" = "allow";
              "nix store ping *" = "allow";
              "nix store diff-closures *" = "allow";

              "git branch *" = "ask";
              "git check-ignore *" = "allow";
              "git diff *" = "allow";
              "git log *" = "allow";
              "git ls-files *" = "allow";
              "git ls-tree *" = "allow";
              "git remote *" = "ask";
              "git rev-list *" = "allow";
              "git rev-parse *" = "allow";
              "git stash *" = "ask";
              "git status *" = "allow";
            };
            "external_directory" = {
              "/nix/store/**" = "allow";
              "/tmp" = "allow";
              "/tmp/*" = "allow";
            };
            "read" = {
              "*" = "allow";
              "*.env" = "deny";
              "*.env.*" = "deny";
              "*.env.example" = "allow";
            };
            "grep" = "allow";
            "glob" = "allow";
            "lsp" = "allow";
            "skill" = "allow";
            "task" = "ask";
            "todowrite" = "allow";
            "webfetch" = "allow";
            "websearch" = "allow";
            "question" = "allow";
          };
          share = "disabled";
          shell = "fish";
          snapshot = false;
          watcher = {
            ignore = ["node_modules/**" "dist/**" ".git/**" ".direnv/**"];
          };
        };

        # Writes cli.json
        cli = {
          theme.name = "system";
          diff_style = "auto";
          mouse = true;
          attention = {
            enabled = true;
            notifications = true;
            sound = true;
            volume = "0.3";
          };
        };

        agents = {};
        commands = {};
        context = '''';
        inherit skills;
        tools = {};
      };
    };
  };
}
