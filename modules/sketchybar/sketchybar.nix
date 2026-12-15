# SketchyBar status bar for AeroSpace: workspaces on the left, the focused
# app in the middle, volume, battery and clock on the right. Colours follow
# the Catppuccin flavour and accent.
#
# AeroSpace doesn't see SketchyBar as a window, so the bar stays put when
# switching workspaces (Zebar was tiled and hidden along with its workspace).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.sketchybar;
  aerospace = config.programs.aerospace.package;
  sketchybar = lib.getExe cfg.finalPackage;

  height = 32;
  workspaces = map (w: w.name) (import ../aerospace/workspaces.nix);

  palette =
    (lib.importJSON "${config.catppuccin.sources.palette}/palette.json")
    .${config.catppuccin.flavor}.colors;
  # SketchyBar colours are 0xAARRGGBB.
  color = alpha: name: "0x${alpha}${lib.removePrefix "#" palette.${name}.hex}";
  colors = {
    COLOR_BAR = color "e6" "mantle";
    COLOR_TEXT = color "ff" "text";
    COLOR_SUBTEXT = color "ff" "subtext0";
    COLOR_ICON = color "ff" config.catppuccin.accent;
    COLOR_FOCUSED = color "ff" config.catppuccin.accent;
    COLOR_FOCUSED_TEXT = color "ff" "crust";
    COLOR_VISIBLE = color "ff" "surface1";
    COLOR_IDLE = color "ff" "surface0";
  };

  plugin =
    name:
    lib.getExe (
      pkgs.writeShellApplication {
        name = "sketchybar-${name}";
        runtimeInputs = [
          aerospace
          cfg.package
        ];
        runtimeEnv = colors // {
          WORKSPACES = lib.concatStringsSep " " workspaces;
        };
        text = builtins.readFile ./plugins/${name}.sh;
      }
    );

  addWorkspace = name: ''
    sketchybar --add item "space.${name}" left \
      --set "space.${name}" \
        drawing=off \
        icon="${name}" \
        icon.font="SF Pro:Semibold:13.0" \
        icon.padding_left=8 \
        icon.padding_right=8 \
        label.drawing=off \
        background.drawing=on \
        background.color="$COLOR_IDLE" \
        click_script="${lib.getExe aerospace} workspace ${lib.escapeShellArg name}"
  '';

  sketchybarrc = pkgs.writeShellApplication {
    name = "sketchybarrc";
    runtimeInputs = [ cfg.package ];
    runtimeEnv = colors;
    text = ''
      sketchybar --add event aerospace_workspace_change

      sketchybar --bar \
        position=top \
        height=${toString height} \
        color="$COLOR_BAR" \
        blur_radius=20 \
        padding_left=6 \
        padding_right=10 \
        display=all

      sketchybar --default \
        updates=when_shown \
        icon.font="JetBrainsMono Nerd Font:Regular:15.0" \
        icon.color="$COLOR_ICON" \
        label.font="SF Pro:Semibold:13.0" \
        label.color="$COLOR_TEXT" \
        padding_left=3 \
        padding_right=3 \
        icon.padding_right=6 \
        background.height=22 \
        background.corner_radius=6

      # One item per workspace, shown and highlighted by the `aerospace` item.
      ${lib.concatMapStrings addWorkspace workspaces}
      sketchybar --add item aerospace left \
        --set aerospace \
          drawing=off \
          updates=on \
          script="${plugin "aerospace"}" \
        --subscribe aerospace \
          aerospace_workspace_change \
          front_app_switched \
          space_windows_change \
          display_change \
          system_woke

      sketchybar --add item front_app center \
        --set front_app \
          display=active \
          icon.drawing=off \
          script="${plugin "front_app"}" \
        --subscribe front_app front_app_switched

      # Right-hand items are laid out right to left.
      sketchybar --add item clock right \
        --set clock \
          icon=$'' \
          update_freq=10 \
          script="${plugin "clock"}" \
        --subscribe clock system_woke

      sketchybar --add item battery right \
        --set battery \
          update_freq=120 \
          script="${plugin "battery"}" \
        --subscribe battery power_source_change system_woke

      sketchybar --add item volume right \
        --set volume \
          updates=on \
          script="${plugin "volume"}" \
        --subscribe volume volume_change

      sketchybar --update
    '';
  };
in
{
  programs.sketchybar = {
    enable = true;
    config.source = lib.getExe sketchybarrc;
  };

  programs.aerospace.settings = {
    # Leave room for the bar. The macOS menu bar is auto-hidden (darwin.nix),
    # so the bar sits at the very top of the screen.
    gaps.outer.top = height + 5;

    # Refresh the workspace items once AeroSpace is up and on every switch.
    after-startup-command = [ "exec-and-forget ${sketchybar} --trigger aerospace_workspace_change" ];
    exec-on-workspace-change = [
      sketchybar
      "--trigger"
      "aerospace_workspace_change"
    ];
  };
}
