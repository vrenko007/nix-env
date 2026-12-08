{
  description = "Vrenko's Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    mac-app-util.url = "github:hraban/mac-app-util";
    mac-app-util.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, home-manager, nix-homebrew, mac-app-util, ... }: {
    # Apply with: sudo darwin-rebuild switch --flake ~/nix#mbp
    darwinConfigurations."mbp" = nix-darwin.lib.darwinSystem {
      specialArgs = { inherit self; };
      modules = [
        mac-app-util.darwinModules.default
        nix-homebrew.darwinModules.nix-homebrew
        home-manager.darwinModules.home-manager
        ./darwin.nix
        ./homebrew.nix
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            # existing dotfiles are renamed to *.pre-hm instead of blocking activation
            backupFileExtension = "pre-hm";
            users.vrenko = import ./home.nix;
          };
        }
      ];
    };
  };
}
