# Host override for the WSL2 host of the work machine.
# Everything shared with wslix lives in home/christoph/wsl; this host adds the
# Toolchains, the Claude Code MCP setup and the
# ssh hosts (it does not reach the private infrastructure).
{
  lib,
  nixosConfig,
  pkgs,
  ...
}: let
  # The last one is the default SDKVersion in cmake-variants.yaml.
  rcarXosPackages = with pkgs; [
    rcar-xos_v4_39_0
    rcar-xos_v4_40_0
    rcar-xos_v4_41_0
  ];
  sdkRoot = p: "${p}/rcar-xos/v${p.version}";

  # The MCP servers' tokens: environment variable -> sops secret. Claude Code
  # expands ${VAR} in the servers' headers; both wrappers below export these.
  mcpTokens = {
    ADMS61_AUTH = "adms61-mcp-token";
    JIRA_AUTH = "jira-token";
    GITLAB_AUTH = "gitlab-token";
  };
  exportTokens = lib.concatStringsSep "\n" (lib.mapAttrsToList
    (var: secret: ''export ${var}="$(cat ${nixosConfig.sops.secrets.${secret}.path} 2>/dev/null)"'')
    mcpTokens);
in {
  imports = [../wsl];

  config = {
    # SDKs and toolchains. Nix downloads the archives
    # from Artifactory (netrc in system/wslren). Versions need an entry in
    # derivations/rcar-xos/versions.nix, rcar-xos-fetch lists the versions on
    # Artifactory and prints those entries.
    home.packages =
      rcarXosPackages
      ++ [
        # Needs the installer in the store, see derivations/qnx-software-center
        pkgs.qnx-software-center
        # Device tree compiler (dtc, fdtoverlay, fdtdump)
        pkgs.dtc
        (pkgs.rcar-xos-fetch.override {
          tokenFile = nixosConfig.sops.secrets."artifactory-token".path;
        })
      ];

    # VS Code CMake Tools kits and variants for the installed SDK versions.
    home.file."cmake-kits.json".text = builtins.toJSON (map (p: {
        name = "Linux Poky ${p.pokyVersion} v${p.version}";
        toolchainFile = "${sdkRoot p}/cmake/toolchain_poky_${lib.replaceStrings ["."] ["_"] p.pokyVersion}.cmake";
      })
      rcarXosPackages);

    home.file."cmake-variants.yaml".source = (pkgs.formats.yaml {}).generate "cmake-variants.yaml" {
      SDKVersion = {
        default = "v${(lib.last rcarXosPackages).version}";
        choices = lib.listToAttrs (map (p: {
            name = "v${p.version}";
            value = {
              short = "v${p.version}";
              long = "v${p.version}";
              settings.rcar-xos_DIR = "${sdkRoot p}/cmake";
            };
          })
          rcarXosPackages);
      };
    };

    # Claude Code CLI with the MCP servers of this host (the shared ones live
    # in homemodules/agentic, which is only enabled on nixinator).
    #
    # The organization's managed settings only allow MCP servers by URL
    # (allowManagedMcpServersOnly, *.renesas.com is on the list), so command
    # based servers - including the wrapper programs.mcp generates for secret
    # files - are blocked. Hence a native http server it is. The token must not
    # end up in the store: the headers reference ${ADMS61_AUTH} etc., which
    # Claude Code expands, and the wrappers export them from the sops secrets
    # (mcpTokens above).
    #
    # The VS Code extension runs its own claude binary, not this package, through
    # claudeCode.claudeProcessWrapper (VS Code's machine settings point it at
    # ~/.local/bin/claude-adms61-wrapper), which runs `<wrapper> <binary> <args>`.
    home.file.".local/bin/claude-adms61-wrapper" = {
      # Replaces the hand-written copy that was there before.
      force = true;
      executable = true;
      text = ''
        #!${pkgs.bash}/bin/bash
        ${exportTokens}
        exec "$@"
      '';
    };

    programs.claude-code = {
      enable = true;

      package = pkgs.symlinkJoin {
        name = "claude-code-adms61";
        inherit (pkgs.claude-code) version meta;
        paths = [pkgs.claude-code];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/claude --run ${lib.escapeShellArg exportTokens}
        '';
      };

      mcpServers = {
        adms61 = {
          type = "http";
          url = "http://boardlab.adwin.renesas.com/mcp";
          headers.Authorization = "\${ADMS61_AUTH}";
        };

        jira = {
          type = "http";
          url = "https://atlassian-mcp.global.renesas.com/jira/mcp";
          headers = {
            "R-Token" = "\${JIRA_AUTH}";
            "R-Atlassian-Site" = "https://onefieldjira.renesas.com";
          };
        };

        # Renesas' MCP gateway for gitlab.global.renesas.com (the instance's
        # own /api/v4/mcp is not enabled). Takes the personal access token
        # as PRIVATE-TOKEN.
        gitlab = {
          type = "http";
          url = "https://gitlab-global-mcp.global.renesas.com/mcp";
          headers = {
            "PRIVATE-TOKEN" = "\${GITLAB_AUTH}";
            "Accept" = "application/json, text/event-stream";
          };
        };
      };
    };

    # This host only reaches the work machines, so the shared ssh hosts of
    # homemodules/ssh (nixinator, servenix, thinknix, ...) are dropped.
    homemodules.ssh.sharedHosts = lib.mkForce false;
    homemodules.atuin.sync.enable = false;

    # Merged into the global ssh config of homemodules/ssh.
    programs.ssh.settings = {
      "hwaci_pc_christoph" = {
        HostName = "hsba6.adwin.renesas.com";
        Port = 10035;
        User = "christoph";
      };

      "hwaci_pc_hwaci" = {
        HostName = "hsba6.adwin.renesas.com";
        Port = 10035;
        User = "hwaci";
      };
    };
  };
}
