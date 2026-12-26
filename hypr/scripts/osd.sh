#!/usr/bin/env bash
# osd.sh volume up|down|mute, mic mute, brightness up|down
# Changes the level, then shows it as one self-replacing notification.
set -euo pipefail

show() { # tag, icon, text, [percent]
    notify-send -a osd -u low -t 1200 -i "$2" \
        -h "string:x-canonical-private-synchronous:$1" ${4:+-h "int:value:$4"} "$3"
}

audio() { # target, tag, label, icon prefix
    local state level
    state=$(wpctl get-volume "$1")
    level=$(awk '{ printf "%d", $2 * 100 + 0.5 }' <<<"$state")
    if [[ $state == *MUTED* ]]; then
        show "$2" "$4-muted" "$3 muted"
    else
        show "$2" "$4-high" "$3 $level%" "$level"
    fi
}

case "${1:-} ${2:-}" in
    "volume up")   wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
                   wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    "volume down") wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    "volume mute") wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    "mic mute")    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle ;;
    # -e4: perceptual steps. -n2: never fully dark.
    "brightness up")   brightnessctl -q -e4 -n2 set 5%+ ;;
    "brightness down") brightnessctl -q -e4 -n2 set 5%- ;;
    *) echo "usage: osd.sh volume up|down|mute | mic mute | brightness up|down" >&2; exit 2 ;;
esac

case "$1" in
    volume)     audio @DEFAULT_AUDIO_SINK@ volume Volume audio-volume ;;
    mic)        audio @DEFAULT_AUDIO_SOURCE@ mic Microphone microphone-sensitivity ;;
    brightness) level=$(brightnessctl -m | cut -d, -f4 | tr -d %)
                show brightness display-brightness "Brightness $level%" "$level" ;;
esac
