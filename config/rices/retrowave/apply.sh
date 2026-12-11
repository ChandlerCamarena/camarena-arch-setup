#!/usr/bin/env bash
# Runs after switch.sh links this rice in. Restores the color scheme
# retrowave always ran with (it is dark through its GTK settings.ini).
gsettings set org.gnome.desktop.interface color-scheme default 2>/dev/null || true
