# shellcheck shell=bash
# 色界 Irokai CLI module: Animated (video) wallpapers.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── animated wallpapers ───────────────────────────────────
lista_animados() { find -H "$ANIM_DIR" -maxdepth 1 -xtype f -regextype posix-extended -iregex "$VID_RE" 2>/dev/null | sort; }
# "<folder>/<whole name>.png", like the light copies: "rain.mp4" of two folders, or a.gif and a.mp4, used to share one picture
# (Fondos.qml and fondos_lista.py build the same path)
ruta_fotograma() { local d="${1%/*}"; echo "$STATE/fotogramas/${d##*/}/${1##*/}.png"; }
fotograma() { # fotograma <video> → path to a still frame of the video (for colours and the lock screen)
    local v="$1" out; out="$(ruta_fotograma "$1")"
    mkdir -p "${out%/*}"
    if { [ ! -s "$out" ] || [ "$v" -nt "$out" ]; } && tiene ffmpeg; then     # also if the video changed under the same name
        ffmpeg -loglevel error -y -ss 1 -i "$v" -frames:v 1 "$out" 2>/dev/null || ffmpeg -loglevel error -y -i "$v" -frames:v 1 "$out"
    fi
    [ -s "$out" ] && echo "$out"
}
fotogramas_que_faltan() { # a thumbnail for every video that has none, when added (the picker used to make them one by one on opening)
    tiene ffmpeg || return 0
    local v out
    while IFS= read -r v; do
        out="$(ruta_fotograma "$v")"
        [ -s "$out" ] && continue
        mkdir -p "${out%/*}"
        # the most representative of the first seconds: many videos start in black. Written aside, never seen half-done
        nice -n 19 ionice -c3 ffmpeg -nostdin -loglevel error -y -threads 2 -t 8 -i "$v" -vf thumbnail=60 -frames:v 1 "$out.$$.png" 2>/dev/null
        if [ -s "$out.$$.png" ]; then mv -f "$out.$$.png" "$out"; else rm -f "$out.$$.png"; fi
    done < <(lista_animados)
}
render_integrada() { # the integrated GPU (Intel/AMD) that draws the desktop → /dev/dri/renderD…
    local d drv; for d in /dev/dri/renderD*; do
        drv="$(basename "$(readlink -f "/sys/class/drm/$(basename "$d")/device/driver")" 2>/dev/null)"
        case "$drv" in i915|xe|amdgpu) echo "$d"; return 0 ;; esac
    done
}
gif_a_video() { # returns what to play: a light copy when needed (H.264, at most screen size and 30 fps)
    # · GIFs are decoded on the CPU; an H.264 copy is decoded on the GPU.
    # · Videos larger than the screen or above 30 fps (4K at 24 fps costs ~4× its 1080p copy).
    local v="$1" an al
    # folder and full name: "rain.mp4" of two folders, or a.gif and a.mp4, used to share one copy (you saw the other video)
    local d="${1%/*}"; local mp4="$CACHE/animados/${d##*/}/${1##*/}.mp4"
    read -r an al <<< "$(tam_pantalla)"
    if [[ "${v,,}" != *.gif ]]; then
        tiene ffprobe || { echo "$v"; return; }
        local w h fps; IFS=, read -r w h fps <<< "$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate -of csv=p=0 "$v" 2>/dev/null)"
        fps="$(awk -F/ '{ printf "%d", ($2 > 0 ? $1 / $2 : $1) }' <<< "${fps:-0}")"
        { [ "${w:-0}" -gt "$an" ] || [ "${h:-0}" -gt "$al" ] || [ "${fps:-0}" -gt 31 ]; } || { echo "$v"; return; }
    fi
    if [ -s "$mp4" ] && [ "$mp4" -nt "$v" ]; then echo "$mp4"; return; fi
    echo "$v"                                           # the original this time; the copy is made in the background for next time
    [ -e "$mp4.tmp.mp4" ] && [ -n "$(find "$mp4.tmp.mp4" -mmin +15 2>/dev/null)" ] && rm -f "$mp4.tmp.mp4"   # ffmpeg died halfway
    local vid=(-c:v libx264 -preset veryfast -crf 20); sin_x264 && vid=(-c:v libvpx-vp9 -deadline realtime -cpu-used 6 -crf 30 -b:v 0)
    tiene ffmpeg && [ ! -e "$mp4.tmp.mp4" ] && { mkdir -p "${mp4%/*}"
        ( nice -n 19 ionice -c3 ffmpeg -loglevel error -y -i "$v" \
              -vf "scale='min($an,iw)':'min($al,ih)':force_original_aspect_ratio=decrease,scale=trunc(iw/2)*2:trunc(ih/2)*2,fps='min(30,source_fps)'" \
              "${vid[@]}" -pix_fmt yuv420p -threads 2 -an "$mp4.tmp.mp4" && mv "$mp4.tmp.mp4" "$mp4" || rm -f "$mp4.tmp.mp4" ) >/dev/null 2>&1 & }
}
salida_animado() { # where the video goes: with several monitors, only the primary one (mpvpaper decodes and
    # draws once per output: with two, GPU use went from ~20 to ~56 %); the rest show the still frame
    monitores_json | python3 -c '
import sys, json
m = [x["name"] for x in json.load(sys.stdin)]
if len(m) <= 1: print("ALL")
else: print(next((n for n in m if not n.startswith(("eDP", "LVDS", "DSI"))), m[0]))' 2>/dev/null || echo ALL
}
poner_animado() {
    local v; v="$(readlink -f "$1")"; [ -f "$v" ] || die "No existe: $1"
    tiene mpvpaper || die "Falta mpvpaper ($(como_instalar mpvpaper))"
    parar_mpvpaper                       # already waits for mpvpaper to exit
    echo "$v" > "$STATE/animado"
    # colours from the frame right away (VS Code, terminal, Discord, borders): the wallpaper hook doesn't handle frames
    local fr; fr="$(fotograma "$v")" && { echo "$fr" > "$STATE/.rapido-ultimo"; wallpaper_set "$fr" >/dev/null; ( colores_tras_foto "$fr" ) & }
    # -p: pause under full-screen windows (saves battery and GPU)
    # decode on the GPU that draws the desktop: with "auto-safe" mpv picks NVDEC and wakes up the NVIDIA card
    local hw="hwdec=auto-safe" dri; dri="$(render_escritorio)"
    local egl=()
    if [ -n "$dri" ] && ! escritorio_nvidia; then
        hw="hwdec=vaapi vaapi-device=$dri gpu-hwdec-interop=vaapi"
        # without this, EGL (glvnd) also loads the NVIDIA driver and wakes the card even if it isn't used
        [ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ] && egl=(env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json)
    fi
    # The video starts when the wallpaper transition ends, which waits ~0.4 s for the colours (it plays over the still frame) and from the same
    # second as that frame (start=1), so the transition lands on that image and the video carries on seamlessly.
    local ms; ms="$(qs_ipc ajuste obtener fondoDuracion)"; [[ "$ms" =~ ^[0-9]+$ ]] || ms=1100
    local espera; espera="$(awk -v m="$ms" 'BEGIN { printf "%.2f", (m + 460) / 1000 }')"
    local inicio="start=1"; [[ "${v,,}" == *.gif ]] && inicio=""
    # game/power-saving mode: the video doesn't play (its still frame shows); it starts on return to normal mode
    if [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" != normal ]; then aviso "Fondo animado" "$(basename "$v") · se moverá al salir del modo $(cat "$STATE/modo")" video-x-generic; return 0; fi
    # Several presses in a row (Super+Alt+W) each started their own mpvpaper after the delay, leaving 4 videos at
    # once (4× GPU and battery). Only the last request starts, and anything still running is stopped first.
    local turno="$$.$RANDOM"; echo "$turno" > "$STATE/.animado-turno"
    ( sleep "$espera"; [ "$(cat "$STATE/.animado-turno" 2>/dev/null)" = "$turno" ] && [ "$(cat "$STATE/animado" 2>/dev/null)" = "$v" ] || exit 0
      parar_mpvpaper; setsid -f "${egl[@]}" mpvpaper -p -o "no-audio loop panscan=1.0 $hw profile=fast $inicio" "$(salida_animado)" "$(gif_a_video "$v")" >/dev/null 2>&1
      sleep 1.5; hyprctl eval 'IROKAI_REVISAR_WIDGETS()' >/dev/null 2>&1 ) 8>&- 9>&- &   # with windows on top, freeze it right away
    aviso "Fondo animado" "$(basename "$v")" video-x-generic
}
cmd_animado() {
    local cur; cur="$(cat "$STATE/animado" 2>/dev/null)"
    case "${1:-elegir}" in
        elegir)
            local f; f=$(lista_animados | sed "s|^$ANIM_DIR/||" | elegir "Fondo animado" "'$IROKAI_HOME/bin/irokai' _preview-video '$ANIM_DIR/{}'")
            [ -n "$f" ] && poner_animado "$ANIM_DIR/$f" ;;
        aleatorio) # a different one from the current (if there's more than one); says so when there are no videos
            local l f; l="$(lista_animados)"; [ -n "$l" ] || die "No hay vídeos en $ANIM_DIR"
            f="$(printf '%s\n' "$l" | grep -vxF -- "$cur" | shuf -n1)"; poner_animado "${f:-$(printf '%s\n' "$l" | head -1)}" ;;
        siguiente)
            mapfile -t L < <(lista_animados); [ ${#L[@]} -gt 0 ] || die "No hay vídeos en $ANIM_DIR"
            local i=0 k; for k in "${!L[@]}"; do [ "${L[$k]}" = "$cur" ] && i=$(( (k + 1) % ${#L[@]} )); done
            poner_animado "${L[$i]}" ;;
        parar)
            parar_mpvpaper; rm -f "$STATE/animado"
            local f; f="$(cat "$STATE/fondo" 2>/dev/null)"; [ -f "$f" ] && poner_fondo "$f" ;;
        restaurar) [ -f "$cur" ] && poner_animado "$cur" ;;
        lista) lista_animados | sed "s|^$ANIM_DIR/|  |" ;;
        buscar)   # animado buscar <topic> [--cantidad N]: looping Full HD videos from MotionBGs into the animated folder
            shift; local q="" cant=8 si=no
            while [ $# -gt 0 ]; do case "$1" in --cantidad) cant="$2"; shift;; --si) si=si;; *) q="${q:+$q }$1";; esac; shift; done
            [ -n "$q" ] || die "Uso: irokai animados buscar <lo que quieras> [--cantidad 8]   (mejor en inglés: rain, city, space…)"
            [[ "$cant" =~ ^[0-9]{1,2}$ ]] || die "La cantidad es un número (1-99)"
            di "${c_b}" "Buscar «$q» en MotionBGs (fondos animados en bucle, Full HD) → $ANIM_DIR"
            di "${c_d}" "Los vídeos son de sus autores y los descargas tú, para tu uso personal. Irokai no los aloja ni los elige."
            if [ "$si" != si ]; then si_o_no "¿Continuar?" s || return 0; fi
            local antes; antes="$(lista_animados | wc -l)"
            python3 -I "$SHARE/buscar_animados.py" "$ANIM_DIR" "$q" "$cant" || return 1
            ( fotogramas_que_faltan ) >/dev/null 2>&1 8>&- 9>&- &
            [ "$(lista_animados | wc -l)" -gt "$antes" ] && di "  " "Ponlos con Super+Alt+W (siguiente) o eligiéndolos con Super+N → ANIMADOS" ;;
        *) poner_animado "$1" ;;
    esac
}
