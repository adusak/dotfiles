# AeroSpace config for macOS, mirroring the Windows work laptop's GlazeWM
# config (workspaces, keybindings, resize mode, placement rules).
#
# Differences from the GlazeWM config:
# - Resizing is in points; AeroSpace has no percentage-based resize.
# - `alt-shift-p` (pause) switches to a binding mode without other bindings,
#   since `enable off` would also release the key needed to turn it back on.
# - `alt-shift-e` (exit) turns AeroSpace off instead of quitting, because
#   launchd keeps it alive. Re-enable it from the menu bar icon.
# - `alt-shift-w` (redraw) has no equivalent.
# - Left/right modifiers aren't distinguished, so `lctrl` is just `ctrl`.
{ lib, ... }:
let
  # Workspace name -> key; key drives alt-<key> / alt-shift-<key>.
  workspaces = lib.listToAttrs (map (w: lib.nameValuePair w.name w.key) (import ./workspaces.nix));

  focusWorkspaceBindings = lib.mapAttrs' (
    name: key: lib.nameValuePair "alt-${key}" "workspace ${name}"
  ) workspaces;
  moveWorkspaceBindings = lib.mapAttrs' (
    name: key:
    lib.nameValuePair "alt-shift-${key}" "move-node-to-workspace --focus-follows-window ${name}"
  ) workspaces;

  # Bind a command template to both HJKL and the arrow keys.
  directions = {
    h = "left";
    j = "down";
    k = "up";
    l = "right";
  };
  directionBindings =
    prefix: command:
    lib.concatMapAttrs (key: direction: {
      "${prefix}-${key}" = "${command} ${direction}";
      "${prefix}-${direction}" = "${command} ${direction}";
    }) directions;

  # Window rules. Regexes are case-insensitive substring matches, and only the
  # first matching rule runs.
  app = regex: "test %{app-name} ~= '${regex}'";
  title = regex: "test %{window-title} ~= '${regex}'";
  float = condition: {
    "if" = condition;
    run = "layout floating";
  };
  place = workspace: regex: {
    "if" = app regex;
    run = "move-node-to-workspace ${workspace}";
  };

  # Cycle through non-empty workspaces on all monitors.
  cycleWorkspace =
    direction:
    "list-workspaces --monitor all --empty no | workspace --stdin --wrap-around ${direction}";
in
{
  programs.aerospace = {
    enable = true;
    launchd.enable = true;
    settings = {
      config-version = 2;

      enable-normalization-flatten-containers = true;
      enable-normalization-opposite-orientation-for-nested-containers = true;

      accordion-padding = 30;
      default-root-container-layout = "tiles";
      default-root-container-orientation = "auto";

      on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];
      automatically-unhide-macos-hidden-apps = false;

      key-mapping.preset = "qwerty";

      gaps = {
        inner.horizontal = 5;
        inner.vertical = 5;
        # The top gap is set in ../sketchybar/sketchybar.nix to leave room for the bar.
        outer = {
          right = 5;
          bottom = 5;
          left = 5;
        };
      };

      on-window-detected = [
        # Never tile screenshot overlays or picture-in-picture.
        (float (app "^cleanshot x$"))
        (float (title "picture.in.picture"))

        # System dialogs and authorization prompts (Touch ID, passwords).
        (float "test %{app-bundle-id} = com.apple.systempreferences")
        (float (app "check ?point|endpoint security"))
        (float (app "^(coreautha|SecurityAgent)$"))

        # Every 1Password window except the main one (titled "1Password") is a
        # prompt (unlock / approve) or Quick Access.
        (float "test %{app-bundle-id} = com.1password.1password && ${title "^(?!1Password$)"}")

        (place "Terminal" "^(ghostty|terminal|iterm2|wezterm)$")
        (place "Communication" "^(microsoft teams.*|microsoft outlook|slack|discord|telegram|element|mail)$")
        (place "Browser" "^(firefox|zen|safari|google chrome|microsoft edge|brave browser)$")
        (place "Development" "^(code|code - insiders|vscodium|zed|xcode|rider|intellij idea.*|pycharm.*|webstorm|phpstorm|clion|goland|datagrip|rubymine|rustrover)$")
        (place "Notes" "^(microsoft onenote|obsidian|notes|textedit|anytype)$")
        (place "Files" "^(finder|marta)$")
        (place "Agents" "^(github.*|claude|cursor|windsurf)$")
      ];

      mode = {
        main.binding =
          directionBindings "alt" "focus --boundaries all-monitors-outer-frame"
          // directionBindings "alt-shift" "move --boundaries all-monitors-outer-frame"
          // focusWorkspaceBindings
          // moveWorkspaceBindings
          // {
            alt-u = "resize width -50";
            alt-p = "resize width +50";
            alt-o = "resize height +50";
            alt-i = "resize height -50";
            alt-r = "mode resize";

            alt-v = "layout tiles horizontal vertical";
            alt-space = "focus --wrap-around dfs-next";
            alt-shift-space = "layout floating tiling";
            ctrl-alt-space = "layout tiling";
            ctrl-alt-f = "fullscreen";
            alt-m = "macos-native-minimize";
            alt-shift-q = "close";

            alt-shift-p = "mode paused";
            alt-shift-e = "enable off";
            alt-shift-r = "reload-config";

            alt-enter = "exec-and-forget /usr/bin/open -na Ghostty";

            alt-pageDown = cycleWorkspace "next";
            alt-pageUp = cycleWorkspace "prev";
            alt-backspace = "workspace-back-and-forth";

            ctrl-alt-shift-a = "move-workspace-to-monitor left";
            ctrl-alt-shift-d = "move-workspace-to-monitor right";
            ctrl-alt-shift-w = "move-workspace-to-monitor up";
            ctrl-alt-shift-s = "move-workspace-to-monitor down";
          };

        # Resize the focused window with HJKL or the arrow keys.
        resize.binding = {
          h = "resize width -50";
          left = "resize width -50";
          l = "resize width +50";
          right = "resize width +50";
          k = "resize height +50";
          up = "resize height +50";
          j = "resize height -50";
          down = "resize height -50";

          esc = "mode main";
          enter = "mode main";
          alt-r = "mode main";
        };

        # All other bindings are passed through until alt-shift-p is pressed again.
        paused.binding.alt-shift-p = "mode main";
      };
    };
  };
}
