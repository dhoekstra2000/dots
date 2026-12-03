{ inputs, pkgs, lib, config, ... }:
{
  imports = [ inputs.luciole.homeModules.default ];

  options = {
    my-noctalia.enable = lib.mkEnableOption "Enable noctalia config";
  };

  config = lib.mkIf config.my-noctalia.enable {
    programs.noctalia = {
      enable = true;
    };

    programs.luciole.enable = true;

    xdg.configFile = {
      "noctalia/noctalia-config.toml".source = ./dots/noctalia-config.toml;
    };
  };
}
