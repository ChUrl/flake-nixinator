{
  lib,
  mylib,
  headless ? false,
  ...
}:
with lib;
with mylib.modules; {
  enable = mkEnableOption "AI coding agents";

  desktop.enable = mkBoolOption (!headless) "Install GUI agent desktop apps (Antigravity, LM Studio, OpenCode Desktop)";

  mcp = {
    enable = mkBoolOption true "Enable shared MCP server integrations";
    context7 = mkBoolOption true "Enable Context7 MCP server (requires context7-api-key sops secret)";
    nixos = mkBoolOption true "Enable NixOS MCP server";
    obsidian = mkBoolOption (!headless) "Enable Obsidian MCP server (requires obsidian-rest-api-key sops secret)";
    sdrangel = mkBoolOption false "Enable SDRangel MCP server";
    svelte = mkBoolOption true "Enable Svelte MCP server";
    shadcn = mkBoolOption true "Enable shadcn MCP server";
    zotero = mkBoolOption (!headless) "Enable Zotero MCP server";
  };

  extraPackages = mkOption {
    type = types.listOf types.package;
    default = [];
    description = "Extra packages available to OpenCode.";
  };

  skills = mkOption {
    type = types.attrsOf (types.oneOf [types.lines types.path types.str]);
    default = {};
    example = {
      git-release = ''
        ---
        name: git-release
        description: Create consistent releases and changelogs
        ---
      '';
    };
    description = ''
      Additional agent skills applied to OpenCode, Claude Code, and Antigravity
      (CLI and desktop/IDE), merged into the built-in ones.
      The key becomes the skill directory name, the value is either inline
      content, a file, or a directory containing a SKILL.md.
    '';
  };
}
