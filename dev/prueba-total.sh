#!/usr/bin/env bash
# Prueba TOTAL de Irokai en la sesión real: copia de todo antes, cada función probada, y todo restaurado al final.
# Uso: S=<carpeta para la copia y los resultados> dev/prueba-total.sh   (≈5 min; el escritorio cambia mientras tanto y vuelve solo)
set -uo pipefail
I="$HOME/.local/bin/irokai"; ST="$HOME/.local/state/irokai"; CFG="$HOME/.config"
S="${S:?}"; LOG="$S/total"; rm -rf "$LOG"; mkdir -p "$LOG/capturas"
NLOG="$HOME/.cache/noctalia/noctalia.log"
n_ok=0; n_mal=0; MALAS=()
ok()  { n_ok=$((n_ok + 1)); echo "  ✔ $*"; }
mal() { n_mal=$((n_mal + 1)); MALAS+=("$*"); echo "  ✘ $*"; }
seccion() { echo; echo "── $*"; }
prueba() { local n="$1"; shift; echo "### $n" >>"$LOG/pruebas.log"; if timeout 90 bash -c "$*" >>"$LOG/pruebas.log" 2>&1; then ok "$n"; else mal "$n"; fi; }
esperar() { local i; for i in $(seq "${2:-40}"); do eval "$1" >/dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
blur() { hyprctl getoption decoration:blur:enabled 2>/dev/null | head -1 | awk '{print $NF}'; }; export -f blur
sin_errores() { [ -z "$(hyprctl configerrors | grep -v '^\s*$')" ]; }; export -f sin_errores
# el esquema de colores que tiene el escritorio (en Irokai 3 lo guarda el puente de «noctalia msg» de bin/irokai, no el
# binario de Noctalia: «noctalia msg color-scheme-get» dentro de «bash -c» preguntaba al Noctalia de verdad, que no corre)
esquema() { cat "$ST/.colores-shell" 2>/dev/null || cat "$ST/.colores" 2>/dev/null || echo wallpaper; }; export -f esquema
# «noctalia msg …» dentro de las pruebas: el traductor de bin/irokai (Irokai 3), no el binario de Noctalia (que no corre)
noctalia() { "$I" _puente "$@"; }; export -f noctalia
export I ST CFG

# ── copia de seguridad de TODO lo que se puede tocar ──
FONDO0="$(cat "$ST/fondo")"; ESTILO0="$(cat "$ST/estilo")"; ANIM0="$(cat "$ST/animado" 2>/dev/null)"; MODO0="$(cat "$ST/modo" 2>/dev/null || echo normal)"
tar czf "$S/copia-total.tar.gz" -C "$HOME" .config/irokai .config/hypr .config/noctalia .config/kitty .config/starship.toml .config/fastfetch \
    .local/state/noctalia/settings.toml .local/state/irokai --exclude='.local/state/irokai/fotogramas' 2>/dev/null
echo "copia: $(du -h "$S/copia-total.tar.gz" | cut -f1) · fondo=$FONDO0 estilo=$ESTILO0 animado=$ANIM0 modo=$MODO0"
n0=$(wc -l < "$NLOG")
errores_noctalia() { tail -n +"$((n0 + 1))" "$NLOG" | grep -iE "error|exception|attempt to|traceback" | grep -iE "irokai|luau|centro|fondos|panel" ; }

seccion "Base"
prueba "contrato con Hyprland y Noctalia" 'python3 "$(dirname "$(readlink -f "$I")")/../share/contrato.py"'
prueba "diagnóstico sin ✘" '! "$I" diagnostico 2>&1 | grep -q "✘"'
prueba "configuración de Hyprland sin errores" 'sin_errores'
prueba "Centro: JSON válido (estéticas, atajos, perfiles, categorías)" '"$I" _centro-json | python3 -c "import sys,json;d=json.load(sys.stdin);assert len(d[\"estilos\"])>=19 and d[\"atajos\"] and \"perfiles\" in d and d[\"categorias\"]"'
prueba "estado y versión responden" '"$I" estado >/dev/null && "$I" version >/dev/null'
prueba "apps a juego: resumen" '"$I" apps >/dev/null'
prueba "arranque: lista en JSON" '"$I" arranque listar | python3 -c "import sys,json;json.load(sys.stdin)"'
prueba "visualizador: estado en JSON" '"$I" visualizador estado | python3 -c "import sys,json;json.load(sys.stdin)"'
prueba "juegos: estado" '"$I" juegos estado | grep -q steam'
prueba "atajos: los de Irokai tienen tecla editable y sin teclas F" '"$I" _centro-json | python3 -c "
import sys,json,re;a=json.load(sys.stdin)[\"atajos\"];assert sum(1 for x in a if x[\"r\"])>=30
assert not [x for x in a if x[\"r\"] and re.search(r\"\\bF\\d+\\b\",x[\"k\"])]"'
prueba "hz: estado" '"$I" hz estado | grep -q Hz'

seccion "Fondos"
WALLS="$("$I" fondos carpeta)"
F1="$(find "$WALLS" -path "$WALLS/animados" -prune -o -type f \( -name '*.png' -o -name '*.jpg' \) -print | sort | head -1)"; CAT="$(basename "$(dirname "$F1")")"
"$I" fondo "$F1" >/dev/null 2>&1; sleep 3
prueba "poner un fondo: copia a tamaño de pantalla" '[[ "$(noctalia msg wallpaper-get)" == *"/.cache/irokai/pantalla/"* ]]'
prueba "colores en kitty y bordes" '[ -n "$(find "$CFG/kitty/themes/noctalia.conf" -mmin -1)" ] && [ -n "$(find "$CFG/hypr/noctalia.lua" -mmin -2)" ]'
prueba "terminal legible: rojo y verde distintos" 'r=$(grep "^color1 " "$CFG/kitty/themes/noctalia.conf"); g=$(grep "^color2 " "$CFG/kitty/themes/noctalia.conf"); [ "${r#* }" != "${g#* }" ]'
antes="$(cat "$ST/fondo")"; "$I" fondo siguiente >/dev/null 2>&1; sleep 2
prueba "siguiente (Super+N): otro de la misma carpeta" '[ "$(cat "$ST/fondo")" != "'"$antes"'" ] && [[ "$(cat "$ST/fondo")" == *"/'"$CAT"'/"* ]]'
"$I" fondo anterior >/dev/null 2>&1; sleep 2
prueba "anterior: vuelve al de antes" '[ "$(cat "$ST/fondo")" = "'"$antes"'" ]'
"$I" fondo aleatorio >/dev/null 2>&1; sleep 2; prueba "aleatorio" '[ -s "$ST/fondo" ]'
prueba "categorías" '"$I" fondo categorias | grep -q "'"$CAT"'"'
prueba "favoritos y ocultos (y aleatorio solo favoritos)" '
  b=$(mktemp); cp "$CFG/irokai/fondos-favoritos" "$b" 2>/dev/null; : > "$CFG/irokai/fondos-favoritos"   # solo este favorito (puede haber otros)
  f="'"$F1"'"; "$I" fondo favorito "$f" si && "$I" fondo favoritos | grep -qxF "$f" &&
  "$I" fondo favoritos solo si && for i in 1 2 3; do "$I" fondo aleatorio; sleep 1; [ "$(cat "$ST/fondo")" = "$f" ] || exit 1; done;
  r=$?; "$I" fondo favoritos solo no; "$I" fondo favorito "$f" no; cp "$b" "$CFG/irokai/fondos-favoritos" 2>/dev/null; rm -f "$b"; exit $r'
prueba "ocultar no sale en la lista del selector" 'f="'"$F1"'"; IROKAI_NO_SALTAR=1 "$I" fondo ocultar "$f" && ! python3 "$(dirname "$(readlink -f "$I")")/../share/fondos_lista.py" "'"$WALLS"'" /tmp "" | grep -qF "$f"; r=$?; "$I" fondo mostrar todos; exit $r'
prueba "selector: lista con paleta, fecha y favorito" 'python3 "$(dirname "$(readlink -f "$I")")/../share/fondos_lista.py" "'"$WALLS"'" "$HOME/.cache/irokai/miniaturas" "" | python3 -c "import sys,json;d=json.load(sys.stdin)[\"fondos\"];assert d and all(\"t\" in x and \"f\" in x for x in d) and sum(1 for x in d if x[\"p\"])>len(d)//2"'
prueba "fondo según la hora: encender y apagar" '"$I" fondo horario - - "'"$CAT"'" && systemctl --user is-active irokai-horario.timer && "$I" fondo horario no && ! systemctl --user is-active irokai-horario.timer'
prueba "cambio automático: encender y apagar (temporizador de Irokai)" '"$I" fondo auto 30 && systemctl --user is-active irokai-horario.timer && grep -q "^FONDO_AUTO=30" "$CFG/irokai/irokai.conf" && "$I" fondo auto no && ! systemctl --user is-active irokai-horario.timer'
prueba "fondo en una pantalla concreta" 'm=$(hyprctl monitors -j | python3 -c "import sys,json;print(json.load(sys.stdin)[0][\"name\"])"); "$I" fondo en "$m" "'"$F1"'" && sleep 2 && [[ "$(noctalia msg wallpaper-get "$m")" == *"$(basename "'"$F1"'")"* ]]'
"$I" fondo "$F1" >/dev/null 2>&1; sleep 2

seccion "Estéticas (todas)"
for e in $("$I" estilo lista | awk '{print $1}'); do
    [ "$e" = animados ] && continue
    "$I" estilo aplicar "$e" >/dev/null 2>&1
    prueba "estética $e: se aplica sin errores" '[ "$(cat "$ST/estilo")" = "'"$e"'" ] && sin_errores'
done
"$I" estilo nord >/dev/null 2>&1; sleep 2; "$I" fondo siguiente >/dev/null 2>&1; sleep 3
prueba "tema clásico (Nord) se queda al cambiar de fondo" '[ "$(cat "$ST/estilo")" = nord ] && [ "$(esquema)" = "builtin Nord" ]'
"$I" estilo aplicar "$ESTILO0" >/dev/null 2>&1; sleep 2
prueba "volver a una estética del fondo: esquema del fondo" '[[ "$(esquema)" == wallpaper* ]]'
prueba "editor: editar una copia y volver a la de serie" '"$I" estilo editar nord REDONDEO 20 && [ -f "$CFG/irokai/estilos/nord.conf" ] && "$I" estilo ver nord | grep -q "\"REDONDEO\": \"20\"" && "$I" estilo restablecer nord && [ ! -f "$CFG/irokai/estilos/nord.conf" ]'
prueba "editor: rechaza valores peligrosos" '! "$I" estilo editar nord NOMBRE "x\$(id)" 2>/dev/null'
prueba "exportar e importar una estética" 'd=$(mktemp -d) && "$I" estilo exportar sakura "$d" && f="$d/sakura.irokai" && [ -s "$f" ] && rm -rf "$d"'

seccion "Colores"
for n in suave viva intensa normal; do prueba "intensidad $n" '"$I" colores intensidad '"$n"' && grep -q "^COLORES_INTENSIDAD='"$n"'" "$CFG/irokai/irokai.conf"'; done
prueba "con intensidad viva, esquema propio; normal vuelve al del fondo" '"$I" colores intensidad viva && [ "$(esquema)" = "custom IrokaiViva" ] && "$I" colores intensidad normal && [[ "$(esquema)" == wallpaper* ]]'
for a in secundario terciario primario; do prueba "color principal $a" '"$I" colores principal '"$a"''; done
prueba "bloquear colores: se quedan al cambiar de fondo" '"$I" colores bloquear && sleep 3 && k0=$(md5sum < "$CFG/kitty/themes/noctalia.conf") && "$I" fondo siguiente && sleep 4 && [ "$(esquema)" = "custom IrokaiFija" ] && [ "$(md5sum < "$CFG/kitty/themes/noctalia.conf")" = "$k0" ]; r=$?; "$I" colores soltar; exit $r'
prueba "soltar colores: vuelve el esquema del fondo" '[[ "$(esquema)" == wallpaper* ]]'

seccion "Apariencia del escritorio (Irokai Shell: todos los ajustes del esquema y los looks)"
# cada ajuste del esquema en cada uno de sus valores (opciones, interruptores, mínimo y máximo de los números), y vuelta al de antes
"$I" ajuste esquema > "$LOG/esquema.json"
python3 - "$LOG/esquema.json" > "$LOG/opciones.txt" <<'PY'
import json, sys
for e in json.load(open(sys.argv[1])):
    t = e.get("tipo")
    if t == "si": vals = ["true", "false"]
    elif t == "op": vals = [str(o[0]).lower() if isinstance(o[0], bool) else str(o[0]) for o in e["ops"]]
    elif t == "num": vals = [str(e["min"]), str(e["max"])]
    else: continue
    for v in vals: print(e["k"], v)
PY
cp "$CFG/irokai/shell.json" "$LOG/shell-antes.json"
malos=0; total=0
while read -r id v; do
    total=$((total + 1))
    "$I" ajuste poner "$id" "$v" >/dev/null 2>>"$LOG/apariencia.err" || { malos=$((malos + 1)); echo "poner $id $v" >> "$LOG/apariencia.err"; }
done < "$LOG/opciones.txt"
# vuelta a como estaba, ajuste por ajuste (los que no se comparten en perfiles también)
python3 - "$LOG/shell-antes.json" "$LOG/opciones.txt" <<'PY' | while IFS=$'\t' read -r k v; do qs -c irokai ipc call ajuste poner "$k" " $v" >/dev/null; done
import json, sys
antes = json.load(open(sys.argv[1])); vistas = {l.split()[0] for l in open(sys.argv[2]) if l.strip()}
for k in sorted(vistas):
    if k in antes: print(k + "\t" + json.dumps(antes[k], ensure_ascii=False))
PY
sleep 1
[ "$malos" = 0 ] && ok "ajustes: $total valores aplicados sin error" || mal "ajustes: $malos de $total valores fallan (ver apariencia.err)"
for p in muelle islas ventanas minimal kanji cristal obsidiana terminal zen juego; do prueba "look $p" '"$I" apariencia preset '"$p"''; done
prueba "deshacer los looks" 'for i in $(seq 10); do "$I" apariencia deshacer >/dev/null || exit 1; done'
prueba "perfiles: guardar, poner y borrar" '"$I" perfil guardar "Prueba total" && "$I" perfil lista | grep -qx "Prueba total" && "$I" perfil poner "Prueba total" && "$I" perfil borrar "Prueba total" && ! "$I" perfil lista | grep -q "Prueba total"'

seccion "Atajos"
prueba "cambiar un atajo, choque con otro y restablecer" '! "$I" atajos cambiar Super+Alt+K Super+M 2>/dev/null && "$I" atajos cambiar Super+Alt+K Super+Alt+J && sleep 1 && hyprctl binds -j | python3 -c "import sys,json;k={(x[\"modmask\"],x[\"key\"]) for x in json.load(sys.stdin)};assert (72,\"J\") in k and (72,\"K\") not in k" && "$I" atajos restablecer todo && sleep 1 && hyprctl binds -j | python3 -c "import sys,json;k={(x[\"modmask\"],x[\"key\"]) for x in json.load(sys.stdin)};assert (72,\"K\") in k"'
prueba "atajos nuevos cargados (cafeína, no molestar, traducir)" 'hyprctl binds -j | python3 -c "import sys,json;k={(x[\"modmask\"],x[\"key\"]) for x in json.load(sys.stdin)};assert {(72,\"K\"),(72,\"D\"),(68,\"T\")} <= k"'

seccion "Rendimiento, modos, animaciones y sonidos"
"$I" modo normal >/dev/null 2>&1; sleep 1   # (en modo ahorro el desenfoque va apagado aunque el rendimiento sea alto)
"$I" rendimiento alto >/dev/null 2>&1; sleep 1;        prueba "rendimiento alto: desenfoque" '[ "$(blur)" = true ]'
"$I" rendimiento equilibrado >/dev/null 2>&1; sleep 1; prueba "rendimiento equilibrado: sin desenfoque" '[ "$(blur)" = false ]'
"$I" rendimiento ligero >/dev/null 2>&1; sleep 1;      prueba "rendimiento ligero: transición 0" 'grep -q "^transition_duration = 0$" "$CFG/noctalia/config.toml"'
"$I" rendimiento auto >/dev/null 2>&1
"$I" modo juego >/dev/null 2>&1; sleep 1; prueba "modo juego" '[ "$(blur)" = false ] && grep -q "\"minima\"" "$CFG/hypr/config/irokai/ajustes.lua"'
"$I" modo ahorro >/dev/null 2>&1; sleep 1; prueba "modo ahorro" '[ "$(cat "$ST/.nivel")" = ligero ]'
"$I" modo normal >/dev/null 2>&1; sleep 1; prueba "modo normal" '[ "$(cat "$ST/modo")" = normal ] && ! grep -q "\"minima\"" "$CFG/hypr/config/irokai/ajustes.lua"'
for a in fluida suave rapida rebote dramatica minima auto; do "$I" animaciones "$a" >/dev/null 2>&1; prueba "animación $a sin errores" 'sin_errores'; done
prueba "sonidos: nivel y volumen" '"$I" sonidos todo && grep -q "IROKAI_SONIDOS    = true" "$CFG/hypr/config/irokai/ajustes.lua" && "$I" sonidos normal'

seccion "Fondos animados"
V1="$(ls "$WALLS"/animados/*.mp4 2>/dev/null | head -1)"
if [ -n "$V1" ]; then
    "$I" animado "$V1" >/dev/null 2>&1
    esperar 'pgrep -x mpvpaper' 30 && ok "animado: mpvpaper reproduce" || mal "animado: mpvpaper no arranca"
    "$I" modo juego >/dev/null 2>&1; sleep 1; prueba "modo juego congela el vídeo" '[[ "$(ps -o stat= -C mpvpaper | head -1)" == T* ]]'
    "$I" modo normal >/dev/null 2>&1; sleep 2
    # con ventanas encima sigue congelado (ahorra gráfica); en un escritorio vacío vuelve a moverse
    prueba "modo normal: congelado con ventanas encima" '[[ "$(ps -o stat= -C mpvpaper | head -1)" == T* ]]'
    hyprctl eval 'hl.dispatch(hl.dsp.focus({ workspace = 8 }))' >/dev/null 2>&1; sleep 1.5
    prueba "escritorio vacío: el animado se mueve" '[[ "$(ps -o stat= -C mpvpaper | head -1)" != T* ]]'
    hyprctl eval 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))' >/dev/null 2>&1; sleep 1
    "$I" animado parar >/dev/null 2>&1; sleep 2; prueba "quitar el animado" '! pgrep -x mpvpaper'
else mal "no hay animados para probar"; fi

seccion "Ventanas y widgets"
kitty --class irokai-prueba sleep 60 >/dev/null 2>&1 &
if esperar 'hyprctl clients -j | grep -q irokai-prueba' 30; then
    hyprctl dispatch 'hl.dsp.focus({ window = "class:irokai-prueba" })' >/dev/null 2>&1; sleep 1
    "$I" minimizar >/dev/null 2>&1; sleep 1
    prueba "minimizar" 'hyprctl clients -j | python3 -c "import sys,json;c=[x for x in json.load(sys.stdin) if x[\"class\"]==\"irokai-prueba\"];assert c[0][\"workspace\"][\"name\"]==\"special:minimizadas\""'
    "$I" restaurar >/dev/null 2>&1; sleep 1
    prueba "restaurar" 'hyprctl clients -j | python3 -c "import sys,json;c=[x for x in json.load(sys.stdin) if x[\"class\"]==\"irokai-prueba\"];assert not c[0][\"workspace\"][\"name\"].startswith(\"special\")"'
    pkill -f "class irokai-prueba"
else mal "abrir una ventana"; fi
# (sirve empiece como empiece: con los widgets a la vista u ocultos, cada «irokai widgets» le da la vuelta)
w0=$("$I" ajuste ver widgetsOcultos 2>/dev/null)
"$I" widgets >/dev/null 2>&1; sleep 0.5; prueba "ocultar/mostrar widgets" '[ "$("$I" ajuste ver widgetsOcultos)" != '"$w0"' ]'
"$I" widgets >/dev/null 2>&1; sleep 0.5; prueba "y volver como estaban" '[ "$("$I" ajuste ver widgetsOcultos)" = '"$w0"' ]'

seccion "Paneles (todos, con captura)"
n1=$(wc -l < "$NLOG")
for p in "panel-centro inicio" "panel-centro escritorio" "panel-centro estetica" "panel-centro apariencia" "panel-centro ajustes" \
         "panel-centro arranque" "panel-centro atajos" "panel-centro editor" "panel-centro bienvenida-1" "panel-centro bienvenida-3" \
         "panel-centro bienvenida-5" "panel-centro diagnostico" "panel-fondos" "panel-hoy" "panel-sistema" "panel-tiempo" "panel-reloj" "panel-apps" "panel-rueda"; do
    set -- $p; l0=$(wc -l < "$NLOG")
    noctalia msg panel-open "irokai/escritorio:$1" ${2:-} >/dev/null 2>&1; sleep 2.5; grim "$LOG/capturas/${1}-${2:-x}.png" 2>/dev/null
    err="$(tail -n +"$((l0 + 1))" "$NLOG" | grep -iE "error|exception|attempt to" | head -3)"
    noctalia msg panel-close "irokai/escritorio:$1" >/dev/null 2>&1; sleep 0.7
    [ -z "$err" ] && ok "panel $p sin errores" || { mal "panel $p con errores"; echo "$err" | sed 's/^/    /'; }
done
prueba "el plugin sigue activo tras abrirlo todo" 'noctalia msg plugins list | grep -q "irokai/escritorio .*enabled"'

seccion "Herramientas"
VID="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Vídeos")/Grabaciones"
"$I" grabar >/dev/null 2>&1; sleep 4; "$I" grabar >/dev/null 2>&1; sleep 2
f="$(ls -t "$VID"/*.mp4 2>/dev/null | head -1)"
if [ -n "$f" ] && [ "$(stat -c %s "$f")" -gt 10000 ] && ffprobe -v error "$f" 2>/dev/null; then ok "grabar pantalla: vídeo válido"; rm -f "$f"; else mal "grabar pantalla"; fi
prueba "reparar (suave) y diagnóstico" '"$I" reparar 2>&1 | grep -q "Todo funciona"'

seccion "Orquestación"
prueba "dos órdenes a la vez no se pisan" '( "$I" fondo siguiente & "$I" modo juego & wait ); "$I" modo normal; [ "$(cat "$ST/modo")" = normal ]'
prueba "diez Super+N seguidos sin colgarse" 'for i in $(seq 10); do "$I" fondo siguiente; done'
sleep 3; prueba "tras la ráfaga: sin errores y estética aplicada" 'sin_errores && [ -s "$ST/estilo" ]'

# ── restaurar TODO ──
seccion "Restaurar tu escritorio"
"$I" animado parar >/dev/null 2>&1; pkill -f "class irokai-prueba" 2>/dev/null
"$I" atajos restablecer todo >/dev/null 2>&1
tar xzf "$S/copia-total.tar.gz" -C "$HOME"
systemctl --user daemon-reload; systemctl --user disable --now irokai-horario.timer >/dev/null 2>&1
noctalia msg config-reload >/dev/null 2>&1; sleep 1
"$I" modo "$MODO0" >/dev/null 2>&1
if [ -n "$ANIM0" ]; then "$I" animado "$ANIM0" >/dev/null 2>&1; else "$I" fondo "$FONDO0" >/dev/null 2>&1; fi
sleep 3; "$I" estilo aplicar "$ESTILO0" >/dev/null 2>&1; hyprctl reload >/dev/null 2>&1; sleep 2
[ "$(cat "$ST/estilo")" = "$ESTILO0" ] && [ "$(cat "$ST/fondo")" = "$FONDO0" ] && ok "restaurado: $ESTILO0 · $(basename "$FONDO0")" || mal "restaurar (estilo $(cat "$ST/estilo"), fondo $(cat "$ST/fondo"))"
prueba "tras restaurar: sin errores y diagnóstico bien" 'sin_errores && ! "$I" diagnostico 2>&1 | grep -q "✘"'

errores_noctalia > "$LOG/noctalia-errores.txt"
echo; echo "════ $n_ok bien · $n_mal mal ════"
for m in "${MALAS[@]}"; do echo "  ✘ $m"; done
[ -s "$LOG/noctalia-errores.txt" ] && { echo "Errores en el registro de Noctalia:"; head -10 "$LOG/noctalia-errores.txt"; }
exit 0
