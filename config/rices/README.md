# Rices

Each folder here with a `theme.json` is a rice. The rice switcher (Quickshell)
and `scripts/switch.sh <name>` make one active. Everything else (keybinds,
window rules, app settings) is shared by every rice and lives in its normal
place under `config/`.

## Layout

```
rices/<name>/
  theme.json      required  palette and style keys, read by every generator
  wallpaper.png   required
  apply.sh        optional  runs after a switch, for settings that are not
                            files (gsettings and the like); must be executable
  templates/      optional  replaces a shared template for this rice only
    gtk-template.css          GTK3 apps: Thunar, Qalculate...  (default: gtk-3.0/)
    hyprlock.conf.template    lock screen                       (default: hypr/)
    rice.css.tpl              Vivaldi UI                         (default: vivaldi-mods/)
  config/         optional  this rice's own config files, symlinked into
                            ~/.config at the same relative path on a switch
    gtk-3.0/settings.ini      GTK base theme and light/dark preference
    gtk-4.0/settings.ini
```

## What a switch does

1. Removes the symlinks the previous rice's `config/` made (listed in
   `~/.config/rices/.links`).
2. Links every file under the new rice's `config/` into `~/.config`. A
   regular file already at that path is replaced if identical, otherwise
   moved aside to `<file>.bak.<epoch>`.
3. Points `hypr/theme.json` and `hypr/wallpapers/wallpaper.png` at the rice.
4. Reruns the generators (GTK, kitty, rofi, nvim, yazi, Vivaldi, hyprlock),
   each preferring the rice's `templates/` file when it has one.
5. Runs the rice's `apply.sh`, then reloads Hyprland, hyprpaper, Quickshell
   and kitty.

GTK apps (Qalculate, Thunar) read their theme at launch: reopen them.

## theme.json keys

Every rice needs `colors`, `bevel`, `layout`, `font` and `terminal_opacity`,
the keys retrowave has. Optional keys a rice can add:

| key | effect |
|---|---|
| `mode` | `"light"` or `"dark"`: Neovim style, Vivaldi Dark Reader mode |
| `panel` | `"style": "soft"` gives rounded translucent Quickshell panels (radius, opacity, border); without it panels keep the bevel look |
| `hypr` | window gaps, border, rounding, inactive opacity, shadow, blur |
| `ansi` | full kitty color table (light rices need one) |
| `font.ui_family` | proportional UI font for templates that use it |

## Rules

- A file under `<rice>/config/` must not be one the base dotfiles deploy
  (`scripts/lib/dotfiles.sh`): `update.sh` would copy over the symlink and
  overwrite the rice's file. `verify-repo.sh` refuses such a commit.
- To make a shared config rice-aware, move the file into every rice's
  `config/` (as was done for GTK's `settings.ini`), or have the shared config
  include a file that each rice ships.

## Adding a rice

Copy an existing rice folder, change `theme.json` and `wallpaper.png`, keep
or drop `templates/` and `config/`, then run `scripts/switch.sh <name>` or
pick it in the rice switcher.
