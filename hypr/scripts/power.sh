#!/usr/bin/env bash
# SUPER + M, or the power button on the bar.
set -euo pipefail

choice=$(printf '%s\n' "Lock" "Suspend" "Log out" "Reboot" "Shut down" |
    rofi -dmenu -i -p Power -theme "$HOME/nixos-config/rofi/menu.rasi") || exit 0

# hyprshutdown asks apps to close first, so nothing unsaved is killed.
case "$choice" in
    "Lock")      loginctl lock-session ;;
    "Suspend")   systemctl suspend ;;
    "Log out")   hyprshutdown ;;
    "Reboot")    hyprshutdown -p "systemctl reboot" ;;
    "Shut down") hyprshutdown -p "systemctl poweroff" ;;
esac
