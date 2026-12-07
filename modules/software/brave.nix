{ pkgs, lib, ... }:

let
  braveFlags = [
    "--restore-last-session"
    "--hide-crash-restore-bubble"
    "--disable-gpu-shader-disk-cache"
    "--disable-features=WaylandFractionalScaleV1"
  ];
in
{
  programs.brave = {
    enable = true;
    package = pkgs.unstable.brave.override {
      commandLineArgs = lib.concatStringsSep " " braveFlags;
    };

    policies = {
      BraveRewardsDisabled = true;
      BraveWalletDisabled = true;
      BraveVPNDisabled = true;
      BraveNewsDisabled = true;
      BraveTalkDisabled = true;
    };
  };
}
