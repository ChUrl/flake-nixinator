{inputs, ...}: {
  imports = [
    # Obsolete modules are kept in "1_deprecated" for reference.

    # My own HM modules
    ./agentic
    ./atuin
    ./bat
    ./beets
    ./btop
    ./cava
    ./chromium
    ./color
    ./docs
    ./dunst
    ./fastfetch
    ./fcitx
    ./firefox
    ./fish
    ./git
    ./helix
    ./impermanence
    ./jellyfin-tui
    ./kitty
    ./lazygit
    ./mpd
    ./neovim
    ./niri
    ./packages
    ./paths
    ./qutebrowser
    ./rmpc
    ./sioyek
    ./sops
    ./ssh
    ./swaync
    ./terminal
    ./tmux
    ./vscode
    ./waybar
    ./yazi
    ./zathura
    ./zed

    # HM modules imported from the flake inputs
    inputs.nix-flatpak.homeManagerModules.nix-flatpak
    inputs.nix-index-database.homeModules.default
    inputs.nixvim.homeModules.nixvim
    inputs.textfox.homeManagerModules.default
    inputs.walker.homeManagerModules.default
    # inputs.codex-desktop-linux.homeManagerModules.default
    # inputs.stylix.homeModules.stylix
    # inputs.direnv-instant.homeModules.direnv-instant
    # inputs.niri.homeModules.niri # Imported by system module
    # inputs.noctalia.homeModules.default
    # inputs.caelestia.homeManagerModules.default
    # inputs.dank-material-shell.homeModules.dank-material-shell
    # inputs.dank-material-shell.homeModules.niri
    # inputs.danksearch.homeModules.default

    # NOTE: Do NOT use this, use the system module (the HM module has to rely on fuse)
    # inputs.impermanence.homeManagerModules.impermanence
  ];
}
