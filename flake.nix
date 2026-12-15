{
  description = "My NixOS systems with flakes, Home Manager, and declarative Flatpaks";

  inputs = {
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0";
    nixpkgs-unstable.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
    home-manager = {
      url = "https://flakehub.com/f/nix-community/home-manager/0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = {
      url = "github:gmodena/nix-flatpak";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    wsf = {
      url = "github:daniel-g-carrasco/wayland-scroll-factor";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      mkHost = import ./modules/core/mkHost.nix inputs;
      system = "x86_64-linux";
    in
    {
      nixosConfigurations = builtins.mapAttrs (name: hostFn: hostFn name) {

        Latitude-NIX = mkHost system "25.11" [
          ./hosts/latitude.nix
          ./users/sergiu/sergiu.nix
          ./users/denisa/denisa.nix
          ./modules/core/system.nix
          ./modules/core/network.nix
          ./modules/core/plymouth.nix
          ./modules/core/nix-ld.nix
          ./modules/hardware/zramSwap.nix
          ./modules/hardware/scrollFactor.nix
          ./modules/services/autoUpdate.nix
          ./modules/services/powerOffOnSleep.nix
          ./modules/services/printing.nix
          ./modules/services/cast.nix
          ./modules/software/packagesDefault.nix
          ./modules/software/roCEI.nix
        ];

        Samsung-BAR = mkHost system "25.11" [
          ./hosts/portable.nix
          ./users/sergiu/sergiu.nix
          ./modules/core/system.nix
          ./modules/core/network.nix
          ./modules/core/unl0kr.nix
          ./modules/core/nix-ld.nix
          ./modules/hardware/portable.nix
          ./modules/software/packagesDefault.nix
          ./modules/services/powerOffNoSleep.nix
          ./modules/services/printing.nix
          ./modules/services/cast.nix
          ./modules/services/syncConfig.nix

        ];

        Samsung-FIT = mkHost system "26.05" [
          ./hosts/portable.nix
          ./users/sergiu/sergiu.nix
          ./modules/core/system.nix
          ./modules/core/network.nix
          ./modules/core/unl0kr.nix
          ./modules/hardware/portable.nix
          ./modules/software/packagesDefault.nix
          ./modules/services/powerOffNoSleep.nix
          ./modules/services/syncConfig.nix
        ];

        Kingston = mkHost system "26.05" [
          ./hosts/portable.nix
          ./users/sergiu/sergiu.nix
          ./modules/core/system.nix
          ./modules/core/network.nix
          ./modules/core/unl0kr.nix
          ./modules/hardware/portable.nix
          ./modules/software/packagesLite.nix
          ./modules/services/powerOffNoSleep.nix
          ./modules/services/syncConfig.nix
        ];

        Unraid-NIX = mkHost system "25.11" [
          ./hosts/vm.nix
          ./users/sergiu/sergiu.nix
          ./modules/core/system.nix
          ./modules/hardware/zramSwap.nix
          ./modules/hardware/tmpfs.nix
          ./modules/hardware/scrollFactor.nix
          ./modules/services/autoUpdate.nix
          ./modules/services/syncConfig.nix
          ./modules/software/packagesLite.nix
        ];
      };
    };
}
