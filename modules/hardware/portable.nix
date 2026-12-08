{ ... }:

{
  imports = [
    ./disableTPM.nix
    ./tmpfs.nix
    ./zramSwap.nix
    ./tuned.nix
    ./scrollFactor.nix
    ./udevRules.nix
  ];

}
