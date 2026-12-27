{
  description = "makmatvey's desktop";
  inputs = {
    windscribe = {
      url = "github:ParkerrDev/nixpkgs-windscribe/403e65248b4b50685f4a72a6fce9f6b009fa6cb2";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, windscribe, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in {
      nixosConfigurations.desktop = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ ./hosts/desktop windscribe.nixosModules.default ];
      };
      homeConfigurations.makmatvey = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ ./home ];
      };
      devShells.${system}.default = import ./modules/development/web.nix { inherit pkgs; };
    };
}
