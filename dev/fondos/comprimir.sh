#!/bin/bash
# De dist/fondos/maestros (4K, 16 bits) a share/originales/fondos: WebP que leen todas las distros; el pixel art, PNG sin pérdida.
set -e; cd "$(dirname "$0")/../.."; M=dist/fondos/maestros; D=share/originales/fondos; mkdir -p $D
[ $# -gt 0 ] || set -- $(cd $M && ls *.png | sed 's/\.png$//')
for e in "$@"; do case $e in
    pixel-*) nice -n 19 magick $M/$e.png -strip -depth 8 -define png:compression-level=9 $D/$e.png ;;
    *) q=84; [[ $e != manga-* ]] || q=70      # (the printed dots of a manga page hide the loss and weigh a lot)
       nice -n 19 magick $M/$e.png -strip -depth 8 -quality $q -define webp:method=6 -define webp:use-sharp-yuv=true $D/$e.webp ;;
esac; done
du -sh $D
