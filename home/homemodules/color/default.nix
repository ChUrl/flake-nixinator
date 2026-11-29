{
  config,
  lib,
  mylib,
  pkgs,
  headless,
  ...
}: let
  inherit (config.homemodules) color;
in {
  options.homemodules.color = import ./options.nix {inherit lib mylib pkgs;};

  config = {
    home.packages = let
      mkPythonColorDef = name: value: "    '${name}': '${value}',";

      # Helper script that processes a visual mode selection and replaces
      # referenced colors in-place with their counterparts in this module.
      # Usage: ":'<,'>!applyColors<cr>"
      applyColors =
        pkgs.writers.writePython3Bin
        "applyColors"
        {
          doCheck = false;
        }
        (builtins.concatStringsSep "\n" [
          "colors: dict[str, str] = {"
          (color.hex
            |> builtins.mapAttrs mkPythonColorDef
            |> builtins.attrValues
            |> builtins.concatStringsSep "\n")
          "}"
          (builtins.readFile ./applyColors.py)
        ]);

      mkBashColorEcho = let
        pastel = "${pkgs.pastel}/bin/pastel";
      in
        name: value: ''printf "%-12s" " ${name}:" && ${pastel} color "${value}" | ${pastel} format hex'';

      # Helper script that prints the color scheme to the terminal
      printNixColors =
        pkgs.writeShellScriptBin
        "printNixColors"
        (builtins.concatStringsSep "\n" [
          ''echo " ${color.scheme}:"''
          ''echo ${lib.concatStrings (lib.replicate 20 "=")}''
          (color.hexS
            |> builtins.mapAttrs mkBashColorEcho
            |> builtins.attrValues
            |> builtins.concatStringsSep "\n")
          ''echo ${lib.concatStrings (lib.replicate 20 "=")}''
        ]);
    in
      (lib.optionals (!headless) [
        applyColors
        printNixColors
      ])
      ++ (lib.optionals color.installPackages [color.iconPackage color.cursorPackage])
      ++ (lib.optionals color.installPackages color.extraPackages);

    # This module sets its own options to the values specified in a colorscheme file.
    homemodules.color = let
      scheme = import ./schemes/${color.scheme}.nix;
      flavor = lib.removePrefix "catppuccin-" color.scheme;
      flavorTitle =
        (lib.toUpper (builtins.substring 0 1 flavor))
        + (builtins.substring 1 (builtins.stringLength flavor) flavor);

      # Add the aliases
      colorDefs =
        scheme
        // {
          accent = scheme.${color.accent};
          accentHl = scheme.${color.accentHl};
          accentDim = scheme.${color.accentDim};
          accentText = scheme.${color.accentText};
        };
    in {
      inherit flavor flavorTitle;
      isDark = flavor != "latte";

      # RRGGBB (0-F)
      hex = colorDefs;

      # #RRGGBB (0-F)
      hexS = lib.mapAttrs (_: v: "#${v}") colorDefs;

      # [RR GG BB] (0-255)
      rgb = lib.mapAttrs (_: mylib.color.hexToRGB) colorDefs;

      # RR,GG,BB (0-255)
      rgbS = lib.mapAttrs (_: mylib.color.hexToRGBString ",") colorDefs;
    };
  };
}
