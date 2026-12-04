{
  lib,
  mylib,
  ...
}:
with lib; {
  enable = mkEnableOption "macOS default application associations via duti";

  associations = mkOption {
    type = types.attrsOf (types.listOf types.str);
    default = {};
    example = literalExpression ''
      {
        "info.sioyek.sioyek" = ["com.adobe.pdf"];
        "com.colliderli.iina" = ["public.movie" ".mkv"];
      }
    '';
    description = ''
      Mapping from macOS bundle identifier to a list of UTIs (e.g. "com.adobe.pdf")
      or dotted file extensions (e.g. ".mkv"). Each entry is applied with role "all".
    '';
  };

  urlSchemes = mkOption {
    type = types.attrsOf (types.listOf types.str);
    default = {};
    example = literalExpression ''
      {
        "com.apple.Safari" = ["http" "https"];
      }
    '';
    description = "Mapping from macOS bundle identifier to a list of URL schemes.";
  };
}
