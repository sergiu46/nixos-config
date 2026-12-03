{ ... }:

{
  boot = {
    # plymouth, showing after LUKS unlock
    plymouth.enable = true;
    # silence first boot output
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "splash"
      "intremap=on"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
  };
}
