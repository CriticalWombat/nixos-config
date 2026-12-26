{ config, lib, pkgs, ... }:

let
  # Rendered at build time; edit wallpaper/wallpaper.svg and rebuild.
  wallpaper = pkgs.runCommand "wallpaper.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert ${../../wallpaper/wallpaper.svg} -o $out
  '';

  # These units hang off graphical-session.target, which Plasma reaches too.
  # Without this they would also start there, giving Plasma a second bar and
  # a fight over notifications.
  onlyInHyprland.Unit.ConditionEnvironment = lib.mkForce [
    "WAYLAND_DISPLAY"
    "XDG_CURRENT_DESKTOP=Hyprland"
  ];
in
{
  # Their config files live in the repo and are linked by dotfiles.nix, so
  # no `settings` here: home-manager would try to write the same paths.
  programs.waybar.enable = true;
  programs.waybar.systemd.enable = true;
  programs.hyprlock.enable = true;
  services.hypridle.enable = true;


  # Not services.swaync: that module always writes swaync/config.json itself.
  home.packages = [ pkgs.swaynotificationcenter ];

  # Password prompts for GUI apps (mounting disks, NetworkManager, ...).
  services.hyprpolkitagent.enable = true;

  systemd.user.services = {
    waybar = onlyInHyprland;
    hypridle = onlyInHyprland;
    swaync = lib.mkMerge [
      onlyInHyprland
      {
        Unit = {
          Description = "Notification daemon and control center";
          PartOf = [ config.wayland.systemd.target ];
          After = [ config.wayland.systemd.target ];
        };
        Service = {
          Type = "dbus";
          BusName = "org.freedesktop.Notifications";
          ExecStart = lib.getExe pkgs.swaynotificationcenter;
          Restart = "on-failure";
        };
        Install.WantedBy = [ config.wayland.systemd.target ];
      }
    ];
    hyprpolkitagent = onlyInHyprland;

    wallpaper = lib.mkMerge [
      onlyInHyprland
      {
        Unit = {
          Description = "Desktop wallpaper";
          PartOf = [ config.wayland.systemd.target ];
          After = [ config.wayland.systemd.target ];
        };
        Service = {
          ExecStart = "${lib.getExe pkgs.swaybg} -m fill -i ${wallpaper}";
          Restart = "on-failure";
        };
        Install.WantedBy = [ config.wayland.systemd.target ];
      }
    ];
  };
}
