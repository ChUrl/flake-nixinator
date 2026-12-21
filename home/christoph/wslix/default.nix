# Host override for the WSL2 host of the home machine.
# Everything shared with wslren lives in home/christoph/wsl; the shared ssh
# hosts of homemodules/ssh (nixinator, servenix, thinknix, ...) stay enabled
# here.
{
  inputs,
  pkgs,
  ...
}: {
  imports = [../wsl];

  home.packages = [
    inputs.masssprings.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
