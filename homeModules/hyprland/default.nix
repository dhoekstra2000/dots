{ pkgs, lib, config, ... }:
{
  options = {
    my-hyprland.enable = lib.mkEnableOption "Enable hyprland config";
  };

  config = lib.mkIf config.my-emacs.enable {
    home.packages = with pkgs; [
      pkgs.kitty
      pkgs.hyprpolkitagent
      pkgs.dunst
      pkgs.hyprlauncher
      pkgs.nautilus
      pkgs.wl-clipboard
      pkgs.waybar
    ];

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      systemd.enable = false;
    };

    xdg.configFile = {
      "hypr/hyprland.lua".source = ./dots/hyprland.lua;
    };
  };
}
