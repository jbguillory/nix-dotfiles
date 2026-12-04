{
  description = "NixOS + home-manager config for my Framework laptop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lazyvim = {
      url = "github:pfassina/lazyvim-nix";
      # Without this, lazyvim drags in its own (2025-07) copy of nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    # Shared with lazyvim, so the lock holds one copy (CI checks this with
    # nix-auto-follow).
    flake-utils.url = "github:numtide/flake-utils";
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code (and other agents), updated daily; nixpkgs lags weeks behind.
    # Used on the Framework only. Their binary cache is deliberately NOT
    # configured: claude-code is a hash-pinned download of Anthropic's own
    # binary, so there is nothing to compile.
    # nixpkgs is deliberately NOT followed: llm-agents tracks a newer
    # nixpkgs-unstable than our pin (following broke on zig_0_17), and its
    # README only supports the nixpkgs it pins in CI.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # Prebuilt nix-index database: `, <cmd>` (comma) runs any nixpkgs tool
    # without installing it, and command-not-found suggests the package.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOS / Framework laptop
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nur,
      nixpkgs,
      home-manager,
      lazyvim,
      ...
    }:
    {
      nixosConfigurations.framework = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit self inputs;
          username = "john.guillory";
        };
        modules = [
          ./hosts/framework
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.users."john.guillory".imports = [
              ./home/home.nix
              ./home/linux
            ];
            home-manager.sharedModules = [ lazyvim.homeManagerModules.default ];
            home-manager.extraSpecialArgs = { inherit inputs nur; };
          }
        ];
      };
    };
}
