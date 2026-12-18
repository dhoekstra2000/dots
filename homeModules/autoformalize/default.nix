{ pkgs, lib, config, ...}:
let
  lean4-skills = pkgs.fetchFromGitHub {
    owner = "cameronfreer";
    repo = "lean4-skills";
    rev = "3f913c66251b8712bb58e6ce83a453fa96e3f94f";
    hash = "sha256-6aPUpLW61XAvZ2+yLY9RhY1/N5zlQtBE3Em/PBANuoc=";
  };
  claudeUsageLog = pkgs.writeShellScriptBin "claude-usage-log" ''
exec ${pkgs.python3}/bin/python3 ${./claude/claude_usage_log.py} "$@"
'';
  hook = mode: [
    {
      hooks = [
        {
          type = "command";
          command =  "${claudeUsageLog}/bin/claude-usage-log ${mode}";
        }
      ];
    }
  ];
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
        (python3.withPackages (p: with p; [ pyyaml ]))
        claudeUsageLog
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
        skills = {
          autoformalize = ./claude/skills/autoformalize;
          lean-exposition = ./claude/skills/lean-exposition;
        };
        settings.hooks = {
          UserPromptSubmit = hook "start";
          Stop = hook "stop";
          SubagentStop = hook "subagent";
        };
      };
    };
}
