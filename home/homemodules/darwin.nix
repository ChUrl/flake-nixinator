{inputs, ...}: {
  imports = [
    # My own HM modules
    ./bat
    ./btop
    ./color
    ./fastfetch
    ./fish
    ./git
    ./impermanence
    ./jellyfin-tui
    ./kitty
    ./lazygit
    ./neovim
    ./packages
    ./paths
    ./sioyek
    ./sops
    ./ssh
    ./terminal
    ./tmux
    ./yazi
    ./zathura

    # HM modules imported from the flake inputs
    inputs.mac-app-util.homeManagerModules.default
    inputs.nixvim.homeModules.nixvim
  ];
}
