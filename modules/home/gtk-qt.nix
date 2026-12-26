{ pkgs, ... }:

{
  gtk = {
    enable = true;
    theme = {
      package = pkgs.catppuccin-gtk.override {
        accents = [ "mauve" ];
        variant = "mocha";
      };
      name = "catppuccin-mocha-mauve-standard";
    };
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
  };

  # No qt.platformTheme here: it exports QT_QPA_PLATFORMTHEME=gtk3 to every
  # session, and under Plasma that makes kwin_wayland load GTK before any
  # display exists and exit ("cannot open display"), so login crash-loops.
  # hypr/hyprland.lua sets it for the Hyprland session only.
  qt.enable = true;

  home.pointerCursor = {
    enable = true;
    package = pkgs.catppuccin-cursors.mochaMauve;
    name = "catppuccin-mocha-mauve-cursors";
    size = 24;
    gtk.enable = true;
  };
}
