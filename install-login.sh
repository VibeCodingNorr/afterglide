#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Installiert das Afterglide-Plugin systemweit, kopiert ein Video an einen Ort, den
# der Anmeldebildschirm (Benutzer "plasmalogin") lesen darf, und stellt es dort ein.
# Die Seite "Anmeldebildschirm" der Systemeinstellungen bietet nur eine feste Liste
# von Hintergründen an; deshalb schreibt dieses Skript die Einstellung selbst nach
# /etc/plasmalogin.conf.
#   pkexec ./install-login.sh [video-datei]
set -euo pipefail
cd "$(dirname "$0")"

[[ $EUID -eq 0 ]] || { echo "Bitte mit pkexec oder sudo ausführen: pkexec $0 [video]"; exit 1; }

PLUGIN_ID=io.github.vibecodingnorr.afterglide
VIDEO_DIR=/usr/share/wallpapers/afterglide
CONF=/etc/plasmalogin.conf

# 1. Plugin systemweit (/usr/share/plasma/wallpapers)
if kpackagetool6 -g -t Plasma/Wallpaper -s "$PLUGIN_ID" >/dev/null 2>&1; then
  kpackagetool6 -g -t Plasma/Wallpaper -u package
else
  kpackagetool6 -g -t Plasma/Wallpaper -i package
fi

# 2. Video für alle lesbar
if [[ -n "${1:-}" ]]; then
  if [[ -f "$1" ]]; then
    # Nur dieses eine Video vorhalten: ältere Kopien entfernen.
    find "$VIDEO_DIR" -maxdepth 1 -type f ! -name "$(basename "$1")" -delete 2>/dev/null || true
    install -Dm644 "$1" "$VIDEO_DIR/$(basename "$1")"
    echo "Video: $VIDEO_DIR/$(basename "$1")"

    # 3. Anmeldebildschirm auf Afterglide mit diesem Video einstellen
    [[ -f $CONF && ! -f $CONF.afterglide-backup ]] && cp -p "$CONF" "$CONF.afterglide-backup"
    w() { kwriteconfig6 --file "$CONF" --group Greeter "$@"; }
    w --key WallpaperPluginId "$PLUGIN_ID"
    g=(--group Wallpaper --group "$PLUGIN_ID" --group General)
    w "${g[@]}" --key Mode 1
    w "${g[@]}" --key VideoFile "file://$VIDEO_DIR/$(basename "$1")"
    w "${g[@]}" --key Speed 1
    w "${g[@]}" --key StillAfterStart false
    w "${g[@]}" --key PromptSlowdown false
    chmod 644 "$CONF"
    echo "Anmeldebildschirm: $CONF eingestellt (wirkt ab dem nächsten Abmelden)."
  else
    echo "Video $1 nicht gefunden." >&2
    exit 2
  fi
fi

# 4. Reste der Vorversion unter altem Namen entfernen
if [[ -d /usr/share/plasma/wallpapers/local.movingbg.water ]]; then
  kpackagetool6 -g -t Plasma/Wallpaper -r local.movingbg.water >/dev/null 2>&1 \
    || rm -rf /usr/share/plasma/wallpapers/local.movingbg.water
  echo "Alte Version (local.movingbg.water) entfernt."
fi
rm -rf /usr/share/wallpapers/moving-bg
