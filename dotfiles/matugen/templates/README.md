Most templates from here are modified versions from https://github.com/InioX/matugen-themes
check it out for extra templates

Run `apply-theme` to regenerate the theme from its last image without changing
wallpapers, or `apply-theme /path/to/image` to choose a different source.
`rWallpaper.sh` updates the theme for `eDP-1` by default; set `THEME_OUTPUT` to
choose another output.

The first 16 terminal colors preserve recognizable ANSI hues. Material colors
still drive the terminal UI and the custom prompt slots (232–255).

GTK 3 and GTK 4 load `gtk.css` from their respective config directories. Those
files import the generated `colors.css`; keep the settings and import files
linked from this repository into `~/.config/gtk-3.0` and `~/.config/gtk-4.0`.

Qt requires `qt5ct` and `qt6ct`. Link `qt`, `qt5ct` and `qt6ct` into `~/.config`.
Hyprland selects their platform plugins with `QT_QPA_PLATFORMTHEME=qt5ct:qt6ct`.
Both use Fusion and the generated `qt/colors.conf` as their custom palette.
Existing applications may need restarting after a color change. Applications
with their own themes and sandboxed apps can require separate configuration.
