{...}: {
  config = {
    home.stateVersion = "26.11";

    homemodules = {
      docs.enable = false;
      packages.minimal = true;
      terminal.enable = true;
    };
  };
}
