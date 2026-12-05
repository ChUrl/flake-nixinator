{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  headless,
  ...
}: let
  inherit (config.homemodules) terminal color;
in {
  options.homemodules.terminal = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf terminal.enable {
    homemodules = {
      atuin.enable = lib.mkDefault true;
      bat.enable = lib.mkDefault true;
      btop.enable = lib.mkDefault true;
      fastfetch.enable = lib.mkDefault true;
      fish.enable = lib.mkDefault true;

      git = {
        enable = lib.mkDefault true;

        userName = lib.mkDefault "Christoph Urlacher";
        userEmail = lib.mkDefault "christoph.urlacher@protonmail.com";
        signCommits = lib.mkDefault true;
      };

      jellyfin-tui.enable = lib.mkDefault (!headless);
      kitty.enable = lib.mkDefault (!headless);
      lazygit.enable = lib.mkDefault true;

      neovim = {
        enable = lib.mkDefault true;
        alias = lib.mkDefault true;
        neovide = lib.mkDefault (!headless);
      };

      ssh.enable = lib.mkDefault true;
      tmux.enable = lib.mkDefault true;
      yazi.enable = lib.mkDefault true;
    };
  };
}
