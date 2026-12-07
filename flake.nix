{
  description = "Home Manager configuration of douwe";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole.url = "github:noctalia-dev/luciole/cachix";
  };

  outputs =
    inputs@{ nixpkgs, home-manager, nixos-hardware, ... }:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;
      pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
    in
      {
        nixosConfigurations = {
       	  ddesktop = lib.nixosSystem {
  	        system = "x86_64-linux";
  	        modules = [
    	        ./hosts/desktop
  	        ];
	        };
          dlaptop = lib.nixosSystem {
  	        system = "x86_64-linux";
  	        modules = [
    	        ./hosts/laptop
              nixos-hardware.nixosModules.lenovo-ideapad-16ach6
  	        ];
	        };
        };
        homeConfigurations = {
          "douwe@desktop" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            
            modules = [ ./homes/desktop.nix ];
          };
          "douwe@laptop" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;

            extraSpecialArgs = { inherit inputs; };
            
            modules = [ ./homes/laptop.nix ];
          };

          "douwe@uu" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;

            extraSpecialArgs = { inherit inputs; };
            
            modules = [ ./homes/uu.nix ];
          };
        };
      };
}
