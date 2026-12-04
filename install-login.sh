#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Installiert das Afterglide-Plugin systemweit und kopiert ein Video an einen Ort,
# den der Anmeldebildschirm (Benutzer "plasmalogin") lesen darf.
#   pkexec ./install-login.sh [video-datei]
set -euo pipefail
cd "$(dirname "$0")"

[[ $EUID -eq 0 ]] || { echo "Bitte mit pkexec oder sudo ausführen: pkexec $0 [video]"; exit 1; }

PLUGIN_ID=io.github.vibecodingnorr.afterglide
VIDEO_DIR=/usr/share/wallpapers/afterglide

# 1. Plugin systemweit (/usr/share/plasma/wallpapers)
if kpackagetool6 -g -t Plasma/Wallpaper -s "$PLUGIN_ID" >/dev/null 2>&1; then
  kpackagetool6 -g -t Plasma/Wallpaper -u package
else
  kpackagetool6 -g -t Plasma/Wallpaper -i package
fi

# 2. Video für alle lesbar
if [[ -n "${1:-}" ]]; then
  if [[ -f "$1" ]]; then
    install -Dm644 "$1" "$VIDEO_DIR/$(basename "$1")"
    echo "Video: $VIDEO_DIR/$(basename "$1")"
  else
    echo "Video $1 nicht gefunden." >&2
    exit 2
  fi
fi

# 3. Reste der Vorversion unter altem Namen entfernen
if [[ -d /usr/share/plasma/wallpapers/local.movingbg.water ]]; then
  kpackagetool6 -g -t Plasma/Wallpaper -r local.movingbg.water >/dev/null 2>&1 \
    || rm -rf /usr/share/plasma/wallpapers/local.movingbg.water
  echo "Alte Version (local.movingbg.water) entfernt."
fi
rm -rf /usr/share/wallpapers/moving-bg
