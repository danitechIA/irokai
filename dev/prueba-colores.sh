#!/usr/bin/env bash
# Prueba de COLORES en la sesión real (Irokai 3): claro/oscuro, colores bloqueados, intensidad, color principal, temas clásicos
# y perfiles, cambiando de fondo entre medias. Copia de todo antes y todo restaurado al final (≈2 min).
# Uso: S=<carpeta para la copia y los resultados> dev/prueba-colores.sh
set -uo pipefail
I="$HOME/.local/bin/irokai"; ST="$HOME/.local/state/irokai"; CFG="$HOME/.config"; CA="$HOME/.cache/irokai"
S="${S:?}"; LOG="$S/colores"; rm -rf "$LOG"; mkdir -p "$LOG/capturas"
n_ok=0; n_mal=0; MALAS=()
ok()  { n_ok=$((n_ok + 1)); echo "  ✔ $*"; }
mal() { n_mal=$((n_mal + 1)); MALAS+=("$*"); echo "  ✘ $*"; }
prueba() { local n="$1"; shift; echo "### $n" >>"$LOG/pruebas.log"; if timeout 90 bash -c "$*" >>"$LOG/pruebas.log" 2>&1; then ok "$n"; else mal "$n"; fi; }
esquema() { cat "$ST/.colores-shell" 2>/dev/null || cat "$ST/.colores" 2>/dev/null || echo wallpaper; }
# la paleta que lee el escritorio: claves Material, el modo pedido y todo legible (texto 4,5:1, acentos 3:1)
paleta_bien() { python3 - "$CA/paleta-rapida.json" "$1" <<'PY'
import json, sys
p = json.load(open(sys.argv[1])); modo = sys.argv[2]
def lum(h):
    h = h.lstrip("#"); f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b
def cr(a, b):
    x, y = sorted((lum(a), lum(b)), reverse=True); return (x + 0.05) / (y + 0.05)
for k in ("primary", "on_primary", "surface", "surface_container", "on_surface", "on_surface_variant"):
    assert isinstance(p.get(k), str), f"falta {k}"
claro = lum(p["surface_container"]) > 0.4
assert claro == (modo == "claro"), f"modo {modo} pero superficie {p['surface_container']}"
assert cr(p["on_surface"], p["surface_container"]) >= 4.5, "texto"
assert cr(p["primary"], p["surface_container"]) >= 3, f"acento {p['primary']} sobre {p['surface_container']}"
assert cr(p["on_primary"], p["primary"]) >= 4, "texto sobre el acento"
print("ok", modo, p["primary"], p["surface_container"])
PY
}
captura() { local m; m=$(hyprctl monitors -j | python3 -c "import json,sys;print([x['name'] for x in json.load(sys.stdin) if x['focused']][0])"); grim -o "$m" -s 0.5 "$LOG/capturas/$1.png" 2>/dev/null; }
export -f esquema paleta_bien; export I ST CFG CA

# ── copia de seguridad ──
FONDO0="$(cat "$ST/fondo")"; ESTILO0="$(cat "$ST/estilo")"; ANIM0="$(cat "$ST/animado" 2>/dev/null)"
tar czf "$S/copia-colores.tar.gz" -C "$HOME" .config/irokai .config/hypr/noctalia.lua .config/kitty .config/noctalia/palettes \
    .local/state/irokai .cache/irokai/paleta-rapida.json .cache/irokai/paleta-fija.json --exclude='.local/state/irokai/fotogramas' 2>/dev/null
echo "copia: fondo=$(basename "$FONDO0") estilo=$ESTILO0 claro=$([ -f "$ST/.claro" ] && echo sí || echo no)"

echo "── Del fondo"
"$I" colores soltar >/dev/null 2>&1; "$I" colores intensidad normal >/dev/null 2>&1; "$I" estilo aplicar "$ESTILO0" >/dev/null 2>&1
"$I" tema oscuro >/dev/null 2>&1; sleep 2
prueba "oscuro: paleta del escritorio bien" 'paleta_bien oscuro'; captura oscuro
"$I" tema claro >/dev/null 2>&1; sleep 2
prueba "claro: paleta del escritorio bien" 'paleta_bien claro'; captura claro
"$I" fondo siguiente >/dev/null 2>&1; sleep 4
prueba "claro sigue al cambiar de fondo" 'paleta_bien claro'
for n in suave viva intensa; do "$I" colores intensidad "$n" >/dev/null 2>&1; sleep 1; prueba "claro + intensidad $n" 'paleta_bien claro'; done
"$I" colores intensidad normal >/dev/null 2>&1
prueba "intensidad normal: esquema del fondo" '[[ "$(esquema)" == wallpaper* ]] && [[ "$(cat "$ST/.colores")" == wallpaper* ]]'
"$I" colores principal terciario >/dev/null 2>&1; sleep 1; prueba "claro + principal terciario" 'paleta_bien claro'
"$I" colores principal primario >/dev/null 2>&1

echo "── Colores bloqueados"
"$I" colores bloquear >/dev/null 2>&1; sleep 2
prueba "bloqueados en claro" 'paleta_bien claro'
p0=$(python3 -c "import json;print(json.load(open('$CA/paleta-rapida.json'))['primary'])")
"$I" fondo siguiente >/dev/null 2>&1; sleep 4
prueba "bloqueados: el acento no cambia con el fondo" '[ "$(python3 -c "import json;print(json.load(open(\"$CA/paleta-rapida.json\"))[\"primary\"])")" = "'"$p0"'" ] && [ "$(esquema)" = "custom IrokaiFija" ]'
"$I" tema oscuro >/dev/null 2>&1; sleep 2
prueba "bloqueados en oscuro" 'paleta_bien oscuro'; captura bloqueados-oscuro
"$I" colores intensidad intensa >/dev/null 2>&1; sleep 1; prueba "bloqueados + intensa" 'paleta_bien oscuro'
"$I" colores intensidad normal >/dev/null 2>&1
"$I" colores soltar >/dev/null 2>&1; sleep 2
prueba "soltar: vuelven los del fondo" '[[ "$(esquema)" == wallpaper* ]] && [[ "$(cat "$ST/.colores")" == wallpaper* ]] && paleta_bien oscuro'

echo "── Temas clásicos"
"$I" estilo aplicar nord >/dev/null 2>&1; sleep 2
prueba "Nord en oscuro" '[ "$(esquema)" = "builtin Nord" ] && paleta_bien oscuro'
"$I" tema claro >/dev/null 2>&1; sleep 2
prueba "Nord en claro (usa su versión oscura, nunca rota)" 'python3 -c "import json;p=json.load(open(\"$CA/paleta-rapida.json\"));assert p[\"primary\"] and p[\"surface\"]"'
"$I" fondo siguiente >/dev/null 2>&1; sleep 3
prueba "Nord se queda al cambiar de fondo" '[ "$(esquema)" = "builtin Nord" ]'
"$I" tema oscuro >/dev/null 2>&1
"$I" estilo aplicar "$ESTILO0" >/dev/null 2>&1; sleep 2
prueba "volver a la estética de antes" '[ "$(cat "$ST/estilo")" = "'"$ESTILO0"'" ]'

echo "── Perfiles: claro y oscuro"
"$I" tema claro >/dev/null 2>&1; "$I" perfil guardar zz-prueba-claro >/dev/null 2>&1
"$I" tema oscuro >/dev/null 2>&1; "$I" perfil guardar zz-prueba-oscuro >/dev/null 2>&1
"$I" perfil poner zz-prueba-claro >/dev/null 2>&1; sleep 3
prueba "perfil claro pone el modo claro" '[ -f "$ST/.claro" ] && paleta_bien claro'
"$I" perfil poner zz-prueba-oscuro >/dev/null 2>&1; sleep 3
prueba "perfil oscuro pone el modo oscuro" '[ ! -f "$ST/.claro" ] && paleta_bien oscuro'
"$I" perfil borrar zz-prueba-claro >/dev/null 2>&1; "$I" perfil borrar zz-prueba-oscuro >/dev/null 2>&1

echo "── Restaurar"
tar xzf "$S/copia-colores.tar.gz" -C "$HOME"
if [ -n "$ANIM0" ]; then "$I" animado "$ANIM0" >/dev/null 2>&1; else "$I" fondo "$FONDO0" >/dev/null 2>&1; fi
sleep 3; "$I" estilo aplicar "$ESTILO0" >/dev/null 2>&1; sleep 2
[ "$(cat "$ST/estilo")" = "$ESTILO0" ] && [ "$(cat "$ST/fondo")" = "$FONDO0" ] && ok "restaurado: $ESTILO0 · $(basename "$FONDO0")" || mal "restaurar"
echo; echo "════ $n_ok bien · $n_mal mal ════"; for m in "${MALAS[@]}"; do echo "  ✘ $m"; done
exit 0
