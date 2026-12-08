{
  lib,
  modulesPath,
  pkgs,
  userVars,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # Nixpkgs
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # --- Boot & Kernel ---
  boot = {
    # Kernel selection
    kernelPackages = pkgs.linuxPackages_latest;
    kernelModules = [ "kvm-intel" ];
    extraModulePackages = [ ];

    # Bootloader
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
        extraFiles = {
          "shell.efi" = "${pkgs.edk2-uefi-shell}/shell.efi";
          "startup.nsh" = "${pkgs.writeText "startup.nsh" ''
            @echo -off
            for %i in FS0 FS1 FS2 FS3 FS4 FS5 FS6 FS7 FS8 FS9
              if exist %i:\EFI\BOOT\BOOTX64.EFI then
                %i:
                \EFI\BOOT\BOOTX64.EFI
              endif
            endfor
          ''}";
        };
        extraEntries = {
          "uefi-shell.conf" = ''
            title Boot from USB (Ventoy)
            efi /shell.efi
            options -nomap -delay 0
          '';
        };
      };
      efi.canTouchEfiVariables = true;
      timeout = 5;
    };

    # Initrd
    initrd = {
      kernelModules = [ ];
      availableKernelModules = [
        "ahci"
        "nvme"
        "rtsx_pci_sdmmc"
        "sd_mod"
        "usb_storage"
        "xhci_pci"
      ];
    };

    # Kernel parameters
    kernelParams = [
      "intel_pstate=active" # Keeps the CPU responsive
      "i915.enable_guc=3" # Enables GuC submission and HuC authentication
      "i915.enable_fbc=1" # Saves battery and reduces heat
      "i915.enable_psr=0" # DISABLING this prevents "hiccups" on Skylake
      "mem_sleep_default=deep" # Deep sleep
    ];
  };

  # --- Filesystems ---
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/4804-E951";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  fileSystems."/" = {
    device = "/dev/disk/by-label/${userVars.btrfs.label}";
    fsType = "btrfs";
    options = [ "subvol=@" ] ++ userVars.btrfs.optsList;
  };

  fileSystems."/home" = {
    device = "/dev/disk/by-label/${userVars.btrfs.label}";
    fsType = "btrfs";
    options = [ "subvol=@home" ] ++ userVars.btrfs.optsList;
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-label/${userVars.btrfs.label}";
    fsType = "btrfs";
    options = [ "subvol=@nix" ] ++ userVars.btrfs.optsList;
    neededForBoot = true;
  };

  # --- Hardware ---
  hardware = {
    cpu.intel.updateMicrocode = true;
    enableRedistributableFirmware = true;
    bluetooth.enable = true;

    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        intel-media-driver
        intel-vaapi-driver
        vpl-gpu-rt # Intel Video Processing Library runtime
        libvdpau-va-gl
      ];
      extraPackages32 = with pkgs.pkgsi686Linux; [
        intel-media-driver
        intel-vaapi-driver
        libvdpau-va-gl
      ];
    };
  };

  # --- Services ---
  services = {
    xserver.videoDrivers = [
      "modesetting"
    ];

    journald.settings.Journal = {
      SystemMaxUse = "500M";
      MaxRetentionSec = "1month";
    };

    # Power management
    power-profiles-daemon.enable = true; # Power profiles for laptops
    thermald.enable = true; # Intel Thermal management
    upower.enable = true; # Power management
    tlp.enable = false; # Disable TLP (conflicts with power-profiles-daemon)

  };

  # --- Firefox (Intel graphics workarounds) ---
  programs.firefox.preferences = {
    # Force-enable hardware because the Intel 520 is blocklisted by default
    "media.hardware-video-decoding.force-enabled" = true;
    "gfx.webrender.compositor.force-enabled" = true;

    # Disable modern codecs your hardware cannot handle
    "media.av1.enabled" = false;

    # Workaround: Disable software fallbacks that cause stutter on this specific driver
    "media.ffvpx.enabled" = false;
    "media.rdd-vpx.enabled" = false;
  };

  environment.sessionVariables = {
    # Override flags for the blocklisted Intel driver
    MOZ_WEBRENDER_ALLOW_FLAGS = "force_enabled";
    # Necessary if the Intel driver crashes inside the Firefox sandbox
    MOZ_DISABLE_RDD_SANDBOX = "1";
    # Direct the system to the Intel Media Driver
    LIBVA_DRIVER_NAME = "iHD";
  };
}
