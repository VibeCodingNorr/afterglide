#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Entfernt Afterglide für den aktuellen Benutzer. Deine Videos in ~/Videos/afterglide bleiben erhalten.
# Desktop und Sperrbildschirm solltest du vorher in der App auf "Aus" stellen.
#   ./uninstall.sh           nur Benutzerinstallation
#   ./uninstall.sh --system  zusätzlich die Anmeldebildschirm-Dateien (fragt nach dem Passwort)
set -euo pipefail

PLUGIN_ID=io.github.vibecodingnorr.afterglide

kpackagetool6 -t Plasma/Wallpaper -r "$PLUGIN_ID" 2>/dev/null || true
rm -f "$HOME/.local/bin/afterglide" \
      "$HOME/.local/share/applications/afterglide.desktop" \
      "$HOME/.local/share/icons/hicolor/scalable/apps/afterglide.svg"
rm -rf "$HOME/.local/share/afterglide" "$HOME/.cache/afterglide"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

if [[ "${1:-}" == "--system" ]]; then
  pkexec sh -c "kpackagetool6 -g -t Plasma/Wallpaper -r $PLUGIN_ID 2>/dev/null; rm -rf /usr/share/wallpapers/afterglide"
fi
echo "Afterglide entfernt. Videos in ~/Videos/afterglide wurden behalten."
