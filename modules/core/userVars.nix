{ configName, lib, ... }:

let
  # Define the lists here so we can use them in the strings below
  btrfsOpts = [
    "noatime"
    "compress=zstd:1"
    "ssd"
    "discard=async"
    "space_cache=v2"
  ];

  f2fsOpts = [
    "noatime"
    "lazytime"
    "atgc"
    "nodiscard"
    "checkpoint_merge"
    "flush_merge"
    "gc_merge"
  ];

  userGroups = [
    "networkmanager"
    "video"
    "render"
    "i2c"
    "dialout"
    "uucp"
    "lp"
  ];

in
{

  inherit userGroups;

  # Where in home directory to store the config
  nixosConfigDir = "/.config/NixOS";

  # The account that owns this repo on disk.
  # Used only where there's no logged-in user.
  primaryUser = "sergiu";

  # Porable boot partition label
  efiLabel =
    let
      len = builtins.stringLength configName;
      first = builtins.substring 0 2 configName;
      last = builtins.substring (lib.max 0 (len - 2)) 2 configName;
    in
    "${lib.toUpper (first + last)}EFI";

  btrfs = {
    label = configName;
    optsList = btrfsOpts;
    optsString = lib.concatStringsSep "," btrfsOpts;
  };

  f2fs = {
    label = configName;
    optsList = f2fsOpts;
    optsString = lib.concatStringsSep "," f2fsOpts;
  };

}
