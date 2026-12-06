{ ... }:

{
  services.logind.settings = {
    Login = {
      HandleSuspendKey = "poweroff";
      HandleHibernateKey = "poweroff";
      HandleLidSwitch = "ignore";

      # Trigger shutdown after idle timeout
      IdleAction = "poweroff";
      IdleActionSec = "3600"; # Time in seconds
    };
  };

  systemd.targets.suspend.enable = false;
  systemd.targets.sleep.enable = false;
}
