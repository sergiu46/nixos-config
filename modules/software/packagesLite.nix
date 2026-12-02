{ pkgs, ... }:

{
  imports = [
    ./tailscale.nix
    ./brave.nix
  ];
  # System-wide packages
  environment.systemPackages = with pkgs; [
    # Gnome extensions
    gnomeExtensions.system-monitor
    gnomeExtensions.alphabetical-app-grid
    gnomeExtensions.top-bar-organizer
    gnomeExtensions.gjs-osk
    # Shell
    curl
    wget
    jq
    file
    traceroute
    tree
    mkpasswd
    nix-tree
    mc
    btop
    usbutils
    fastfetch
    # Utilities
    git
    cryptsetup
    flashbench
    # Unstable apps
    unstable.telegram-desktop
    unstable.bitwarden-desktop
  ];

}
