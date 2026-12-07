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

    xdg.dataFile = {
      "noctalia/wallpaper.jpg".source = ./dots/2026-07-08_15-40-49.jpg;
    };

    home.packages = [
      (pkgs.writeShellApplication {
        name = "noctalia-theme-switch-hook.sh";
        text = ''
emacsclient -e '(dh/toggle-cp-light-dark-mode)'
'';
      })
    ];
  };
}
