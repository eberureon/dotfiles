{
  description = "Leon's nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Manages the Homebrew installation itself (adopts an existing /opt/homebrew)
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      nix-homebrew,
    }:
    let
      system = "aarch64-darwin";

      # Every host = shared modules (./modules) + one host file (./hosts/<name>.nix)
      mkDarwin =
        hostModule:
        nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs self; };
          modules = [
            nix-homebrew.darwinModules.nix-homebrew
            ./modules
            hostModule
          ];
        };
    in
    {
      # Build and activate with:
      # $ sudo darwin-rebuild switch --flake .#<name>
      # Without `#<name>`, darwin-rebuild uses the Mac's LocalHostName.
      darwinConfigurations = {
        # Generic config for a fresh Mac, used by ./bootstrap.sh when no host matches
        default = mkDarwin ./hosts/default.nix;
        "Leons-MacBook-Pro" = mkDarwin ./hosts/leons-macbook-pro.nix;
        "MAC001434" = mkDarwin ./hosts/mac001434.nix;
      };

      # Reuse the modules from another flake: inputs.dotfiles.darwinModules.default
      darwinModules.default = ./modules;

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-rfc-style;
    };
}
