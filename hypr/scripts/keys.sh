#!/usr/bin/env bash
# SUPER + H: searchable list of gestures (hypr/gestures.txt) and every bind,
# read live from Hyprland so it always matches hyprland.lua.
set -euo pipefail
repo="$HOME/nixos-config"

binds() {
    hyprctl binds -j | jq -r '
        def bit($n): (. / $n | floor) % 2 == 1;
        def mods: [ (if bit(64) then "SUPER" else empty end),
                    (if bit(4)  then "CTRL"  else empty end),
                    (if bit(8)  then "ALT"   else empty end),
                    (if bit(1)  then "SHIFT" else empty end) ];
        def pretty: { "mouse:272": "drag", "mouse:273": "right-drag",
                      "mouse_down": "scroll down", "mouse_up": "scroll up",
                      "grave": "`", "equal": "=", "minus": "-", "comma": ",",
                      "period": ".", "bracketleft": "[", "bracketright": "]" }[.] // .;
        .[] | select((.description // "") != "")
            | (.description | capture("^(?<s>[^:]+): (?<d>.*)$")) as $x
            | "\($x.s): \((.modmask | mods) + [.key | pretty] | join(" + "))|\($x.d)"'
}

{ cat "$repo/hypr/gestures.txt"; binds; } |
    awk -F'|' '{ split($1, a, ": "); printf "%-11s %-30s %s\n", a[1], substr($1, length(a[1]) + 3), $2 }' |
    rofi -dmenu -i -p Keys -theme "$repo/rofi/keys.rasi" >/dev/null || true
