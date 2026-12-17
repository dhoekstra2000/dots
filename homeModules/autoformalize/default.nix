{ pkgs, lib, config, ...}:
let
  lean4-skills = pkgs.fetchFromGitHub {
    owner = "cameronfreer";
    repo = "lean4-skills";
    rev = "3f913c66251b8712bb58e6ce83a453fa96e3f94f";
    hash = "sha256-6aPUpLW61XAvZ2+yLY9RhY1/N5zlQtBE3Em/PBANuoc=";
  };
in
{
  options = {
    my-autoformalize.enable = lib.mkEnableOption "Enable Claude Code Autoformalize Suite";
  };

  config = lib.mkIf config.my-autoformalize.enable
    {
      home.packages = with pkgs; [
        elan
        curl
        ripgrep
        poppler-utils
        lean-lsp-mcp
        python3
      ];

      programs.vscodium = {
        enable = true;
        package = pkgs.vscodium;
        profiles.default.extensions = with pkgs.vscode-extensions; [
          leanprover.lean4
          tamasfe.even-better-toml
        ];
      };

      programs.claude-code = {
        enable = true;
        mutableSettings = true; # keep ~/.claude/settings.json writable
        mcpServers.lean-lsp = {
          type    = "stdio";
          command = "${pkgs.lean-lsp-mcp}/bin/lean-lsp-mcp";
          args    = [ ];
        };
        plugins.lean4 = "${lean4-skills}/plugins/lean4";
        skills.autoformalize = ./claude/skills/autoformalize;
      };
    };
}
