{ pkgs, lib, config, ...}: {
  options = {
    my-claude-code.enable = lib.mkEnableOption "Enable Claude Code";
  };

  config = lib.mkIf config.my-claude-code.enable {
    programs.claude-code.enable = true;
  };
}
