{ pkgs, ... }:

{
  services.power-profiles-daemon.enable = false;
  services.thermald.enable = true; # Runs on Dell/standard Intel; safely exits on dytc ThinkPads

  environment.systemPackages = [ pkgs.tuned ];

  services.tuned = {
    enable = true;
    ppdSupport = true; # Preserves GNOME's native top-bar power mode toggle across all machines
    ppdSettings = {
      main = {
        default = "balanced";
        battery_detection = false;
      };
      profiles = {
        performance = "throughput-performance";
        balanced = "portable-balanced";
        power-saver = "powersave";
      };
    };
    profiles."portable-balanced" = {
      main = {
        summary = "Quiet balanced profile across heterogeneous hardware";
        include = "balanced";
      };
      cpu = {
        energy_performance_preference = "balance_power";
      };
      acpi = {
        # Tuned safely skips this if a host lacks /sys/firmware/acpi/platform_profile
        platform_profile = "low-power";
      };
    };
  };
}
