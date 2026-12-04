#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds the KDE shader (.qsb) and preview.html from src/water.glsl.
# Usage: ./build.sh            build only
#        ./build.sh install    build and install/update the wallpaper plugin
set -euo pipefail
cd "$(dirname "$0")"

QSB=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
OUT=package/contents/shaders
mkdir -p "$OUT"

{
  cat src/header.frag
  cat src/water.glsl
  echo 'void main() {'
  echo '    vec2 fragCoord = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y) * resolution;'
  echo '    fragColor = vec4(waterColor(fragCoord), 1.0) * qt_Opacity;'
  echo '}'
} > "$OUT/water.frag"

"$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$OUT/water.frag.qsb" "$OUT/water.frag"
"$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$OUT/blend.frag.qsb" src/blend.frag
echo "Shader: $OUT/water.frag.qsb, $OUT/blend.frag.qsb"

python3 - <<'EOF'
body = open('src/water.glsl').read()
tpl = open('src/preview.template.html').read()
open('preview.html', 'w').write(tpl.replace('/*BODY*/', body))
EOF
echo "Vorschau: preview.html"

if [[ "${1:-}" == "install" ]]; then
  if kpackagetool6 -t Plasma/Wallpaper -s io.github.vibecodingnorr.afterglide >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Wallpaper -u package
  else
    kpackagetool6 -t Plasma/Wallpaper -i package
  fi
fi
