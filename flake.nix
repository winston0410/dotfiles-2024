{
  description = "My system flake";

  # REF https://github.com/Mic92/sops-nix
  # investigate later
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    nur.url = "github:nix-community/NUR/master";
    nur.inputs.nixpkgs.follows = "nixpkgs";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # Pin the 0.13 nightly and the Nixpkgs revision used by its cached CI build.
    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay/9ba88f5b4ff993503646908d7f88b346229ab531";
    neovim-nightly-overlay.inputs.nixpkgs.url = "github:NixOS/nixpkgs/8d8c1fa5b412c223ffa47410867813290cdedfef";

    openspec.url = "github:Fission-AI/OpenSpec";
    openspec.inputs.nixpkgs.follows = "nixpkgs";

    # FIXME cannot build sbcl correctly
    # mac-app-util.url = "github:hraban/mac-app-util";
    # mac-app-util.inputs.nixpkgs.follows = "nixpkgs";

    emmylua-analyzer-rust.url = "github:EmmyLuaLs/emmylua-analyzer-rust";
    emmylua-analyzer-rust.inputs.nixpkgs.follows = "nixpkgs";
    emmylua-analyzer-rust.inputs.rust-overlay.follows = "rust-overlay";

    nixd.url = "github:nix-community/nixd";
    nixd.inputs.nixpkgs.follows = "nixpkgs";
    nixd.inputs.flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    darwin.inputs.nixpkgs.follows = "nixpkgs";

    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";

    # Home manager
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixpkgs-firefox-darwin.url =
      "github:bandithedoge/nixpkgs-firefox-darwin?rev=7ae689d7b8a17209854d7966641d4201926f12c7";
    nixpkgs-firefox-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, nixd, darwin, rust-overlay
    , sops-nix, nur, nixpkgs-firefox-darwin, ... }@inputs:

    let
      inherit (self) outputs;
      lib = nixpkgs.lib;
      darwinArmSystem = "aarch64-darwin";
      linuxArmSystem =
        builtins.replaceStrings [ "darwin" ] [ "linux" ] darwinArmSystem;
      linuxAmdSystem = "x86_64-linux";

      overlays = [ nur.overlays.default ];

      darwinArmPkgs = import nixpkgs {
        config.allowUnfree = true;
        system = darwinArmSystem;
        overlays = overlays
          ++ [ rust-overlay.overlays.default nixpkgs-firefox-darwin.overlay ];
      };
      linuxAmdPkgs = import nixpkgs {
        config.allowUnfree = true;
        system = linuxAmdSystem;
        overlays = overlays;
      };

      linuxArmPkgs = import nixpkgs {
        config.allowUnfree = true;
        system = linuxArmSystem;
        overlays = overlays;
      };

      darwin-builder = nixpkgs.lib.nixosSystem {
        system = linuxArmSystem;
        modules = [
          "${nixpkgs}/nixos/modules/profiles/nix-builder-vm.nix"
          {
            virtualisation.host.pkgs = darwinArmPkgs;
            # REF https://github.com/NixOS/nixpkgs/issues/229542
            system.nixos.revision = nixpkgs.lib.mkForce null;
          }
        ];
      };
    in {
      homeConfigurations = {
        "darwin-work" = home-manager.lib.homeManagerConfiguration {
          pkgs = darwinArmPkgs;
          extraSpecialArgs = {
            inherit inputs outputs;
            system = darwinArmSystem;
          };
          modules = [
            # inputs.mac-app-util.homeManagerModules.default
            inputs.sops-nix.homeManagerModules.sops
            ./home-manager/darwin.nix
            ./home-manager/darwin-work.nix
          ];
        };
        "darwin" = home-manager.lib.homeManagerConfiguration {
          pkgs = darwinArmPkgs;
          extraSpecialArgs = {
            inherit inputs outputs;
            system = darwinArmSystem;
          };
          modules = [
            # inputs.mac-app-util.homeManagerModules.default
            inputs.sops-nix.homeManagerModules.sops
            ./home-manager/darwin.nix
          ];
        };
        "linux" = home-manager.lib.homeManagerConfiguration {
          pkgs = linuxAmdPkgs;
          extraSpecialArgs = {
            inherit inputs outputs;
            system = linuxAmdSystem;
          };
          modules = [
            inputs.sops-nix.homeManagerModules.sops
            ./home-manager/linux.nix
          ];
        };

        "devcontainer-arm" = home-manager.lib.homeManagerConfiguration {
          pkgs = linuxArmPkgs;
          extraSpecialArgs = {
            inherit inputs outputs;
            system = linuxArmSystem;
          };
          modules = [
            inputs.sops-nix.homeManagerModules.sops
            ./home-manager/devcontainer.nix
          ];
        };

        "wsl" = home-manager.lib.homeManagerConfiguration {
          pkgs = linuxAmdPkgs;
          extraSpecialArgs = {
            inherit inputs outputs;
            system = linuxAmdSystem;
          };
          modules =
            [ inputs.sops-nix.homeManagerModules.sops ./home-manager/wsl.nix ];
        };
      };

      nixosConfigurations = {
        hugo = nixpkgs.lib.nixosSystem {
          system = linuxAmdSystem;
          modules =
            [ ./nixos/hugo/configuration.nix sops-nix.nixosModules.sops ];
          specialArgs = { inherit inputs outputs; };
        };
      };

      darwinConfigurations = {
        "darwin" = darwin.lib.darwinSystem {
          system = darwinArmSystem;
          modules = [{
            # REF https://nix-community.github.io/home-manager/options.xhtml#opt-programs.zsh.enableCompletion
            environment.pathsToLink = [ "/share/zsh" ];

            nix.distributedBuilds = true;
            nix.buildMachines = [{
              hostName = "localhost";
              sshUser = "builder";
              system = linuxArmSystem;
              maxJobs = 4;
              supportedFeatures = [ "kvm" "benchmark" "big-parallel" ];
              protocol = "ssh-ng";
            }];

            launchd.daemons.darwin-builder = {
              command =
                "${darwin-builder.config.system.build.macos-builder-installer}/bin/create-builder";
              serviceConfig = {
                KeepAlive = true;
                RunAtLoad = true;
                StandardOutPath = "/var/log/darwin-builder.log";
                StandardErrorPath = "/var/log/darwin-builder.log";
                WorkingDirectory = "/etc/nix/";
              };
            };
          }];
        };
      };
    };
}
