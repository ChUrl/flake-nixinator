{...}: {
  config = {
    home.stateVersion = "26.11";

    homemodules = {
      # vps uses public DNS and cannot resolve *.local.chriphost.gay
      atuin.sync.enable = false;
      docs.enable = false;
      packages.minimal = true;
      terminal.enable = true;
    };
  };
}
