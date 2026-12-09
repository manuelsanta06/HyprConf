#!/usr/bin/env bash

set -o pipefail

geometry=$(hyprctl clients -j | jq -r --argjson active "$(hyprctl activeworkspace -j | jq -r .id)" '.[] | select(.workspace.id == $active) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' | slurp) || exit
[[ -n $geometry ]] || exit

image=$(mktemp) || exit
trap 'rm -f -- "$image"' EXIT

grim -g "$geometry" "$image" || exit
wl-copy --type image/png < "$image"
