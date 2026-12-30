{ pkgs, lib, config, ... }:
{
  options = {
    my-emacs.enable = lib.mkEnableOption "Enable emacs config";
  };

  config = lib.mkIf config.my-emacs.enable {
    home.packages = with pkgs; [
      imagemagick
      sqlite
      ltex-ls-plus
      diction
      ripgrep
      fd
      nixd
    ];
    
    programs.emacs = {
      enable = true;
      package = pkgs.emacs-pgtk;
      extraPackages = epkgs: with epkgs; [
        catppuccin-theme
	      doom-modeline
        doom-themes
        evil
        evil-collection
        evil-escape
	      orderless
	      corfu
	      vertico
	      marginalia
        consult
	      cape
	      which-key
	      pdf-tools
	      auctex
	      cdlatex
	      yasnippet
	      magit
        git-gutter
	      nix-mode
        projectile
        org-roam
        org-noter
        citar
        citar-org-roam
        biblio
        lsp-ltex-plus
        writegood-mode
        smog
        flycheck
      ];
    };

    home.file."emacs-dots" = {
      target = ".emacs.d";
      recursive = true;
      source = ./dots;
    };

    services.emacs = {
      enable = true;
      startWithUserSession = "graphical";
      client.enable = true;
    };
  };
}
