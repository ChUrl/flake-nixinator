{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) docs;
in {
  options.homemodules.docs = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf docs.enable {
    home = {
      packages =
        (lib.optional docs.inkscape.enable pkgs.inkscape)
        ++ (lib.optional docs.texlive.enable pkgs.texliveFull)
        ++ (lib.optional docs.typst.enable pkgs.typst);

      file =
        {
          ".indentconfig.yaml".source = ../../../config/latex/.indentconfig.yaml;
          ".indentsettings.yaml".source = ../../../config/latex/.indentsettings.yaml;
        }
        // lib.optionalAttrs (docs.obsidianVaultPath != null) {
          "${docs.obsidianVaultPath}/christex.sty".source = ../../../config/latex/christex.sty; # For old obsidian notes
          "${docs.obsidianVaultPath}/.vimrc".source = ../../../config/obsidian/.vimrc;
          "${docs.obsidianVaultPath}/latex_snippets.json".source = ../../../config/obsidian/latex_snippets.json;
          "${docs.obsidianVaultPath}/.obsidian/snippets/latex_preview.css".source = ../../../config/obsidian/css_snippets/latex_preview.css;
          "${docs.obsidianVaultPath}/.obsidian/snippets/center_image.css".source = ../../../config/obsidian/css_snippets/center_image.css;
          "${docs.obsidianVaultPath}/.obsidian/snippets/fullwidth_image.css".source = ../../../config/obsidian/css_snippets/fullwidth_image.css;
          "${docs.obsidianVaultPath}/.obsidian/snippets/justify_text.css".source = ../../../config/obsidian/css_snippets/justify_text.css;
          "${docs.obsidianVaultPath}/.obsidian/snippets/bordered_image.css".source = ../../../config/obsidian/css_snippets/bordered_image.css;
        };
    };
  };
}
