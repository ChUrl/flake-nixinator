{...}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  systemmodules = {
    docker.enable = false;
    monitoring-agent.enable = false;

    network = {
      useNetworkManager = true;
      wireless.enable = true;
      vpn.enable = true;
    };
  };

  services.xserver = {
    # Configure keymap in X11
    xkb.layout = "de";
    xkb.variant = "nodeadkeys";
  };

  # The current system was installed on 22.05, do not change.
  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken.
  system.stateVersion = "26.11";
}
