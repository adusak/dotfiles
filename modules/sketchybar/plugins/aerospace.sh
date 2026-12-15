# Shows each AeroSpace workspace that exists (has windows or is on screen) on
# the display it belongs to, and highlights the focused one. Run by the hidden
# `aerospace` item on AeroSpace's workspace-change trigger and on app, window
# and display changes, so one query updates every workspace item at once.
#
# Env from sketchybar.nix: WORKSPACES (space-separated names, each with a
# `space.<name>` item) and the COLOR_* values.

# AeroSpace may not be running yet at login; its startup command triggers us again.
workspaces=$(aerospace list-workspaces --all \
  --format '%{workspace}|%{workspace-is-focused}|%{workspace-is-visible}|%{monitor-appkit-nsscreen-screens-id}') ||
  exit 0

args=()
for name in $WORKSPACES; do
  args+=(--set "space.$name" drawing=off)
done

while IFS='|' read -r name focused visible display; do
  # Skip workspaces created outside the config; they have no item.
  case " $WORKSPACES " in
  *" $name "*) ;;
  *) continue ;;
  esac

  if [ "$focused" = true ]; then
    background=$COLOR_FOCUSED
    text=$COLOR_FOCUSED_TEXT
  elif [ "$visible" = true ]; then
    # Shown on another monitor.
    background=$COLOR_VISIBLE
    text=$COLOR_TEXT
  else
    background=$COLOR_IDLE
    text=$COLOR_SUBTEXT
  fi

  args+=(--set "space.$name" drawing=on display="$display"
    background.color="$background" icon.color="$text")
done <<<"$workspaces"

sketchybar "${args[@]}"
