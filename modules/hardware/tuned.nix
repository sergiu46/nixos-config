{ pkgs, lib, ... }:

{
  services.power-profiles-daemon.enable = false;
  services.thermald.enable = true;

  environment.systemPackages = [ pkgs.tuned ];

  services.tuned = {
    enable = true;
    ppdSupport = true;
    profiles."balanced-custom" = {
      main = {
        summary = "Quiet balanced profile";
        include = "balanced";
      };
      cpu.energy_performance_preference = "balance_power";
      acpi.platform_profile = "low-power";
    };
  };

  environment.etc."tuned/ppd.conf".source = lib.mkForce (
    pkgs.writeText "ppd.conf" ''
      [main]
      default=balanced
      battery_detection=false

      [profiles]
      power-saver=powersave
      balanced=balanced-custom
      performance=throughput-performance
    ''
  );
}
