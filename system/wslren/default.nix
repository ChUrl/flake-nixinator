# NixOS-WSL host of the work machine (Intel integrated graphics, no NVIDIA).
# Everything shared with wslix lives in system/wsl; this host adds the Renesas
# toolchain access (R-Car xOS, QNX) and its own secrets file.
{
  config,
  username,
  ...
}: {
  imports = [../wsl];

  # The Windows machine points mesa at its Intel integrated adapter.
  environment.sessionVariables.MESA_D3D12_DEFAULT_ADAPTER_NAME = "Intel";

  # Per-host secrets file (user-password is declared via bootSecrets in system/default.nix).
  systemmodules.sops-nix.sopsFile = ./secrets.yaml;

  sops = {
    secrets."adms61-mcp-token" = {
      owner = username;
    };

    secrets."jira-token" = {
      sopsFile = ./secrets.yaml;
      owner = username;
    };

    # GitLab personal access token (scope api) for the GitLab MCP gateway
    # (home/christoph/wslren) and scripts using the REST API.
    secrets."gitlab-token" = {
      owner = username;
    };

    # Artifactory access token for rcar-xos-fetch (derivations/rcar-xos-fetch)
    secrets."artifactory-token" = {
      owner = username;
    };

    # The same token as netrc for the nix-daemon, so builtin:fetchurl can
    # download the R-Car xOS archives (derivations/rcar-xos). Artifactory takes
    # the access token as basic-auth password, the login is the token subject.
    templates."nix-netrc".content = ''
      machine artifactory.global.renesas.com
        login christoph.urlacher.yf@renesas.com
        password ${config.sops.placeholder."artifactory-token"}
    '';
  };

  nix.settings.netrc-file = config.sops.templates."nix-netrc".path;

  # Plain docker, not the systemmodule.
  # The user is already in the docker group (system/default.nix).
  virtualisation.docker = {
    enable = true;
    autoPrune.enable = true;
  };
}
