# Shows the output volume. `volume_change` passes the new level in INFO; at
# startup it's empty, so read it from macOS.
volume=${INFO:-}
if [ "$SENDER" != volume_change ] || [ -z "$volume" ]; then
  volume=$(osascript -e 'output volume of (get volume settings)')
fi

# Font Awesome glyphs in the Nerd Font: volume off / down / up.
if [ "$volume" = "missing value" ]; then
  # No adjustable output, e.g. some digital audio interfaces.
  sketchybar --set "$NAME" drawing=off
  exit 0
elif [ "$volume" -eq 0 ]; then
  icon=$''
elif [ "$volume" -lt 50 ]; then
  icon=$''
else
  icon=$''
fi

sketchybar --set "$NAME" drawing=on icon="$icon" label="$volume%"
