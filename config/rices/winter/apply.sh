#!/usr/bin/env bash
# Runs after switch.sh links this rice in. Settings that are not files:
# GTK4/libadwaita apps and portals read the color scheme from gsettings.
gsettings set org.gnome.desktop.interface color-scheme prefer-light 2>/dev/null || true
