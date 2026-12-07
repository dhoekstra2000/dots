{ config, pkgs, lib, ... }:

{
  imports = [
    ../homeModules
  ];
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "douwe";
  home.homeDirectory = "/home/douwe";

  targets.genericLinux.enable = true;

  fonts.fontconfig.enable = true;

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "26.05"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = [
    pkgs.iosevka
    pkgs.cascadia-code
    pkgs.papers
    pkgs.showtime
    pkgs.pdf4qt
    pkgs.inkscape
    pkgs.tor-browser
    pkgs.bitwarden-desktop
  ];

  # This hopefully solves the refresh of the apps manu
  xdg = {
    enable = true;
    mime.enable = true;
  };


  my-hyprland.enable = true;
  wayland.windowManager.hyprland = {
    enable = lib.mkForce true;
    package = lib.mkForce pkgs.hyprland;
    systemd.enable = lib.mkForce true;
  };
  
  my-noctalia.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Douwe Hoekstra";
        email = "dev@dhoekstra.xyz";
      };
      init.defaultBranch = "main";
    };
  };

  my-emacs.enable = true;

  programs.texlive = {
    enable = true;
    extraPackages = tpkgs: {
      inherit (tpkgs) scheme-full;
    };
  };

  programs.thunderbird = {
    enable = true;
    languagePacks = [ "en-GB" "nl" ];
  };

  programs.firefox.enable = true;

  programs.vscodium.enable = true;

  programs.libreoffice.enable = true;

  programs.sioyek.enable = true;

  programs.devenv.enable = true;
  
  nix = {
    package = pkgs.nix;
    settings = {
      extra-substituters = [ "https://noctalia.cachix.org" ];
      extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
    };
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
