{inputs, ...}: {
  imports = [
    # My own HM modules
    ./agentic
    ./atuin
    ./bat
    ./btop
    ./color
    ./docs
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
    inputs.nix-index-database.homeModules.default
    inputs.nixvim.homeModules.nixvim
  ];
}
