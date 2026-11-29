{
  lib,
  mylib,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "Enable Document Support (e.g. LaTeX)";

  texlive.enable = mkBoolOption true "Install TeX Live (texliveFull)";
  typst.enable = mkBoolOption true "Install Typst";
  inkscape.enable = mkBoolOption true "Install Inkscape";

  obsidianVaultPath = mkOption {
    type = types.nullOr types.str;
    default = "Notes/Obsidian/Chriphost";
    description = "Home-relative path to the Obsidian vault for snippet/vimrc deployment (null to skip).";
  };
}
