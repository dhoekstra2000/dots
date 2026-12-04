{ inputs, pkgs, lib, config, ... }:
{
  options = {
    my-hyprland.enable = lib.mkEnableOption "Enable hyprland config";
  };

  config = lib.mkIf config.my-hyprland.enable {
    home.packages = with pkgs; [
      pkgs.kitty
      pkgs.hyprpolkitagent
      pkgs.dunst
      pkgs.wl-clipboard
    ];

    home.pointerCursor = {
      enable = true;
      package = pkgs.adwaita-icon-theme;
      name = "Adwaita";
      size = 24;
      dotIcons.enable = true;
      gtk.enable = true;
      hyprcursor.enable = true;
    };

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
