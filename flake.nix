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
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };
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
              inputs.noctalia-greeter.nixosModules.default
    	        ./hosts/desktop
  	        ];
	        };
          dlaptop = lib.nixosSystem {
  	        system = "x86_64-linux";
  	        modules = [
              inputs.noctalia-greeter.nixosModules.default
              nixos-hardware.nixosModules.lenovo-ideapad-16ach6
    	        ./hosts/laptop
  	        ];
	        };
        };
        homeConfigurations = {
          "douwe@desktop" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;

            extraSpecialArgs = { inherit inputs; };
            
            modules = [
              inputs.noctalia.homeModules.default
              ./homes/desktop.nix
            ];
          };
          "douwe@laptop" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;

            extraSpecialArgs = { inherit inputs; };
            
            modules = [
              inputs.noctalia.homeModules.default
              ./homes/laptop.nix
            ];
          };

          "douwe@uu" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;

            extraSpecialArgs = { inherit inputs; };
            
            modules = [
              inputs.noctalia.homeModules.default
              ./homes/uu.nix
            ];
          };
        };
      };
}
