{
  pkgs,
  stateVersion,
  config,
  ...
}:

{
  home.username = "sergiu";
  home.homeDirectory = "/home/sergiu";
  home.stateVersion = stateVersion;
  programs.bash.enable = true;
  imports = [
    ../../modules/software/vscode.nix
  ];

  # autostart bitwarden
  xdg.configFile."autostart/bitwarden.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Bitwarden
    Exec=${pkgs.unstable.bitwarden-desktop}/bin/bitwarden --autostart
    Icon=bitwarden
    X-GNOME-Autostart-enabled=true
    StartupNotify=false
    Terminal=false
  '';

  # GNOME customization
  dconf = {
    enable = true;
    settings = {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        gtk-theme = "Adwaita-dark";
        show-battery-percentage = true;
      };
      # Show week numbers in calendar
      "org/gnome/desktop/calendar" = {
        show-weekdate = true;
      };
      # Lock on screen off
      "org/gnome/desktop/screensaver" = {
        lock-enabled = true;
      };
      # Disable mouse acceleration
      "org/gnome/desktop/peripherals/mouse" = {
        accel-profile = "flat";
      };
      "org/gnome/shell" = {
        enabled-extensions = [
          pkgs.gnomeExtensions.system-monitor.extensionUuid
          pkgs.gnomeExtensions.alphabetical-app-grid.extensionUuid
          pkgs.gnomeExtensions.top-bar-organizer-plus.extensionUuid
        ];
        favorite-apps = [
          "org.gnome.Nautilus.desktop"
          "brave-browser.desktop"
          "com.brave.Browser.desktop"
          "firefox.desktop"
          "org.telegram.desktop.desktop"
          "brave-hnpfjngllnobngcgfapefoaidbinmjnm-Default.desktop"
          "com.github.iwalton3.jellyfin-mpv-shim.desktop"
          "brave-fhgggiedobllialjnmigjemojboomian-Default.desktop"
          "brave-gnkgkkpgflmdnfamhhclhoedndmefacg-Default.desktop"
          "codium.desktop"
          "org.gnome.Console.desktop"
          "bitwarden.desktop"
        ];
      };
    };
  };

  # GTK Dark theme
  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    gtk4.theme = config.gtk.theme; # or null to adopt the new default
    gtk3.extraConfig.gtk-application-prefer-dark-theme = 1;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = 1;
  };

  # System monitor to left
  dconf.settings."org/gnome/shell/extensions/top-bar-organizer-plus" = {
    left-box-order = [
      "activities"
      "system-monitor@gnome-shell-extensions.gcampax.github.com"
    ];
  };

  # Configure the SSH Client to use bitwarden
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        IdentityAgent = "~/.bitwarden-ssh-agent.sock";
        # SetEnv trebuie definit ca un set de atribute, nu ca un string
        SetEnv = {
          TERM = "xterm-256color";
        };
      };
    };
  };

  # Git setup
  programs.git = {
    enable = true;
    settings = {
      user.name = "Sergiu";
      user.email = "sergiu@example.com";
    };
  };

}
