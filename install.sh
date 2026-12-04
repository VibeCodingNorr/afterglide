#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Baut und installiert Afterglide für den aktuellen Benutzer:
#   App           -> ~/.local/bin/afterglide
#   Plugin-Daten  -> ~/.local/share/afterglide (package/, install-login.sh)
#   Startmenü     -> ~/.local/share/applications/afterglide.desktop
#   Plasma-Plugin -> ~/.local/share/plasma/wallpapers/io.github.vibecodingnorr.afterglide
set -euo pipefail
cd "$(dirname "$0")"

./build.sh install
cmake -S gui -B gui/build -G Ninja -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build gui/build

BIN="$HOME/.local/bin"
DATA="$HOME/.local/share/afterglide"
mkdir -p "$BIN" "$DATA" "$HOME/.local/share/applications"
install -m755 gui/build/afterglide "$BIN/afterglide"
rm -rf "$DATA/package"
cp -r package "$DATA/package"
install -m755 install-login.sh "$DATA/install-login.sh"
install -Dm644 gui/icons-app/afterglide.svg "$HOME/.local/share/icons/hicolor/scalable/apps/afterglide.svg"
install -m644 gui/afterglide.desktop "$HOME/.local/share/applications/afterglide.desktop"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
echo "Fertig. Starten mit: afterglide  (oder im Startmenü: Afterglide)"
