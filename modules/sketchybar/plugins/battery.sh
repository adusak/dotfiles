# Shows battery level and charging state; hidden on Macs without a battery.
info=$(pmset -g batt)
percent=$(grep -Eo '[0-9]+%' <<<"$info" | head -n 1 | tr -d '%' || true)

if [ -z "$percent" ]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

# Font Awesome glyphs in the Nerd Font: bolt, then battery full to empty.
if grep -q "AC Power" <<<"$info"; then
  icon=$''
elif [ "$percent" -ge 80 ]; then
  icon=$''
elif [ "$percent" -ge 60 ]; then
  icon=$''
elif [ "$percent" -ge 35 ]; then
  icon=$''
elif [ "$percent" -ge 10 ]; then
  icon=$''
else
  icon=$''
fi

sketchybar --set "$NAME" drawing=on icon="$icon" label="$percent%"
