{ pkgs, ... }:
{
  programs.hyprland = {
    enable = true;
    withUWSM = true; # recommended for most users
    xwayland.enable = true; # Xwayland can be disabled.
  };

  environment.sessionVariables = {
    # Hint electron apps to use wayland
    NIXOS_OZONE_WL = "1";
  };

  hardware.graphics.enable = true;

  # hyprlock is installed by home-manager, which cannot add a PAM service.
  # Without one it falls back to the `su` rules.
  security.pam.services.hyprlock = { };

  # waybar, swaync, hypridle, hyprlock, the wallpaper and the polkit agent
  # come from modules/home/session.nix.
  environment.systemPackages = with pkgs; [
    libnotify
    rofi
    jq # hypr/scripts/keys.sh
    hyprshutdown # closes apps gracefully on log out / power off

    # Hardware keys
    brightnessctl
    playerctl

    # Screenshots
    grim
    slurp
    hyprshot
    swappy
    hyprpicker

    # Clipboard history
    wl-clipboard
    cliphist

    # Network + volume dialogs for the waybar modules
    networkmanagerapplet
    pavucontrol
  ];

  xdg.portal.enable = true;
  xdg.portal.extraPortals = [
    pkgs.xdg-desktop-portal-gtk
    pkgs.xdg-desktop-portal-hyprland
  ];
}
