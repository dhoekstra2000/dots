{ inputs, pkgs, lib, config, ... }:
{
  imports = [ inputs.luciole.homeModules.default ];

  options = {
    my-hyprland.enable = lib.mkEnableOption "Enable hyprland config";
  };

  config = lib.mkIf config.my-emacs.enable {
    home.packages = with pkgs; [
      pkgs.kitty
      pkgs.hyprpolkitagent
      pkgs.dunst
      pkgs.wl-clipboard
    ];

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      systemd.enable = false;
    };

    programs.noctalia = {
      enable = true;

      settings = {
        theme = {
          mode = "dark";
          source = "builtin";
          builtin = "Catpuccin";
        };
      };
    };

    programs.luciole.enable = true;

    xdg.configFile = {
      "hypr/hyprland.lua".source = ./dots/hyprland.lua;
    };
  };
}
