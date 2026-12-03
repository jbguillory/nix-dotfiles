{
  description = "My Darwin + NixOS system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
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
    twofctl = {
      url = "git+https://code.il2.gamewarden.io/gamewarden/platform/2fctl.git?ref=refs/tags/0.5.2";
      # Without this, 2fctl is built with a 2024-08 nixpkgs (and that era's Go stdlib).
      inputs.nixpkgs.follows = "nixpkgs";
      # 2fctl locks a 2024-08 gomod2nix that uses darwin.apple_sdk_11_0, which
      # current nixpkgs removed; use a current gomod2nix instead.
      inputs.gomod2nix.follows = "gomod2nix";
    };
    gomod2nix = {
      url = "github:nix-community/gomod2nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    # Shared by lazyvim and gomod2nix, so the lock holds one copy
    # (CI checks this with nix-auto-follow).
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
      twofctl,
      nix-darwin,
      nixpkgs,
      home-manager,
      lazyvim,
      ...
    }:
    let
      overlays = [
        twofctl.overlays.default
        # 2fctl's flake hardcodes version = "0.4.7"; label the build with the pinned tag
        (final: prev: {
          twofctl = prev.twofctl.overrideAttrs (old: rec {
            version = "0.5.2";
            ldflags = [ "-X code.il2.gamewarden.io/gamewarden/platform/2fctl/cmd.Version=${version}" ];
          });
        })
      ];

      # home-manager wiring shared by both hosts; only the user and the
      # platform-specific home module differ.
      homeManagerFor = { user, homeModules }: {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "backup";
        home-manager.users.${user} = { imports = [ ./home/home.nix ] ++ homeModules; };
        home-manager.sharedModules = [ lazyvim.homeManagerModules.default ];
        home-manager.extraSpecialArgs = { inherit inputs nur; };
      };
    in
    {
      darwinConfigurations."MacBook-Pro" = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        specialArgs = { inherit self inputs; };
        pkgs = import nixpkgs {
          system = "aarch64-darwin";
          config.allowUnfree = true;
          inherit overlays;
        };
        modules = [
          ./hosts/macbook
          home-manager.darwinModules.home-manager
          (homeManagerFor {
            user = "john.guillory";
            homeModules = [ ./home/darwin.nix ];
          })
          { nix.enable = false; }
        ];
      };

      nixosConfigurations.framework = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit self inputs; username = "john.guillory"; };
        # No 2fctl overlay here: 2fctl is Mac-only, so the Framework never
        # touches the private GitLab input.
        modules = [
          ./hosts/framework
          home-manager.nixosModules.home-manager
          (homeManagerFor {
            user = "john.guillory";
            homeModules = [ ./home/linux ];
          })
        ];
      };

      darwinPackages = self.darwinConfigurations."MacBook-Pro".pkgs;
    };
}
