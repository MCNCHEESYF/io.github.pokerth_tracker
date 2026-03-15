#!/bin/sh
# Wrapper de lancement pour le Flatpak PokerTH Tracker
# Force XWayland pour le HUD overlay
export QT_QPA_PLATFORM=xcb
exec python3 /app/share/pokerth-tracker/main.py "$@"
