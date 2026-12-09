{ pkgs, ... }:

{
  services.power-profiles-daemon.enable = false;
  services.thermald.enable = true;

  environment.systemPackages = [ pkgs.tuned ];

  services.tuned = {
    enable = true;
    ppdSupport = true;
    ppdSettings = {
      main = {
        default = "balanced";
        battery_detection = false;
      };
      profiles = {
        performance = "throughput-performance";
        balanced = "balanced-custom";
        power-saver = "powersave";
      };
    };
    profiles."balanced-custom" = {
      main = {
        summary = "Quiet balanced profile";
        include = "balanced";
      };
      cpu = {
        energy_performance_preference = "balance_power";
      };
      acpi = {
        platform_profile = "low-power";
      };
    };
  };
}
