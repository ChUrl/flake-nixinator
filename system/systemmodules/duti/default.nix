{
  config,
  lib,
  mylib,
  pkgs,
  username,
  ...
}: let
  inherit (config.systemmodules) duti;

  assocLines = lib.concatLists (
    lib.mapAttrsToList
    (bundleId: types: map (t: "${bundleId} ${t} all") types)
    duti.associations
  );

  schemeLines = lib.concatLists (
    lib.mapAttrsToList
    (bundleId: schemes: map (s: "${bundleId} ${s}") schemes)
    duti.urlSchemes
  );

  dutiConfig = pkgs.writeText "duti.conf" (
    lib.concatStringsSep "\n" (assocLines ++ schemeLines) + "\n"
  );
in {
  options.systemmodules.duti = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf duti.enable {
    environment.systemPackages = [pkgs.duti];

    system.activationScripts.postActivation.text = lib.mkAfter ''
      # Apply declarative default file/URL handlers for ${username}
      launchctl asuser "$(id -u -- ${username})" sudo --user=${username} -- \
        ${pkgs.duti}/bin/duti ${dutiConfig}
    '';
  };
}
