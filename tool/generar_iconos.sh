#!/usr/bin/env bash
# Genera los iconos de la web y de Android a partir de assets/icono/icono.svg.
# Necesita ImageMagick 7 (comando magick).
# Uso, desde la carpeta del proyecto: tool/generar_iconos.sh
set -euo pipefail
cd "$(dirname "$0")/.."

svg=assets/icono/icono.svg
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Pasa un SVG a PNG de 1024 px con fondo transparente.
a_png() {
  magick -background none -density 192 "$1" "$2"
}

# Guarda un PNG del tamaño pedido, sin metadatos.
guardar() {
  magick "$1" -resize "$2x$2" -depth 8 -strip -define png:exclude-chunks=date,time "$3"
}

# Tres versiones del dibujo:
#   redondo:  el icono tal cual, con las esquinas redondeadas.
#   cuadrado: el fondo ocupa todo; el sistema lo recorta a su forma (maskable).
#   dibujo:   solo la cartera, sin fondo, para el icono adaptativo de Android.
#             Android lo recorta en círculo, gota, etc., así que se reduce al
#             80 % para que nunca se corte la cartera.
a_png "$svg" "$tmp/redondo.png"
sed 's/ rx="112"//' "$svg" > "$tmp/cuadrado.svg"
a_png "$tmp/cuadrado.svg" "$tmp/cuadrado.png"
grep -v 'width="512" height="512"' "$svg" > "$tmp/dibujo.svg"
a_png "$tmp/dibujo.svg" "$tmp/dibujo_grande.png"
magick "$tmp/dibujo_grande.png" -resize 80% -background none -gravity center \
  -extent 1024x1024 "$tmp/dibujo.png"

# Web
guardar "$tmp/redondo.png" 32 web/favicon.png
guardar "$tmp/redondo.png" 192 web/icons/Icon-192.png
guardar "$tmp/redondo.png" 512 web/icons/Icon-512.png
guardar "$tmp/cuadrado.png" 192 web/icons/Icon-maskable-192.png
guardar "$tmp/cuadrado.png" 512 web/icons/Icon-maskable-512.png

# Android: el icono normal mide 48 dp y el adaptativo 108 dp.
res=android/app/src/main/res
for par in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  carpeta=${par%%:*}
  escala=${par##*:}
  normal=$(awk "BEGIN { print int(48 * $escala) }")
  adaptativo=$(awk "BEGIN { print int(108 * $escala) }")
  guardar "$tmp/redondo.png" "$normal" "$res/mipmap-$carpeta/ic_launcher.png"
  guardar "$tmp/dibujo.png" "$adaptativo" "$res/mipmap-$carpeta/ic_launcher_foreground.png"
done

echo "Iconos generados."
