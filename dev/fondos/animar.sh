#!/bin/bash
# Los animados: 240 fotogramas a 30 fps (8 s, bucle exacto) en 1080p → VP9 en share/originales/animados. VP9 porque lo leen todas las
# distros (Fedora no trae H.264) y lo decodifica la gráfica. Uso: dev/fondos/animar.sh [nombre…]
set -eo pipefail; cd "$(dirname "$0")"; ./hacer.sh; cd ../..; M=dist/fondos; D=share/originales/animados; mkdir -p $D $M/maestros-anim; cp $M/motor $M/motor-anim
[ $# -gt 0 ] || set -- retro-rejilla sakura-noche mecha-hud lofi-lluvia
for e in "$@"; do s=$(date +%s); T=$M/maestros-anim/$e.mkv
    nice -n 19 $M/motor-anim --anima $e 240 .5 "${HILOS:-4}" | nice -n 19 ffmpeg -nostdin -loglevel error -y -f rawvideo -pix_fmt rgb48le -s 1920x1080 -r 30 -i - -c:v ffv1 -threads 2 -pix_fmt gbrp16le $T
    for p in 1 2; do nice -n 19 ffmpeg -nostdin -loglevel error -y -i $T -vf "scale=out_color_matrix=bt709:out_range=tv:sws_dither=ed,format=yuv420p" -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libvpx-vp9 \
        -crf "${CRF:-30}" -b:v 0 -g 240 -row-mt 1 -threads 4 -deadline good -cpu-used 1 -pass $p -passlogfile $M/$e -an $([ $p = 1 ] && echo "-f null /dev/null" || echo "-movflags +faststart $D/$e.mp4"); done
    rm -f $M/$e-0.log; echo "$e $(($(date +%s) - s)) s $(stat -c %s $D/$e.mp4)"
done
