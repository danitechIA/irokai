#!/bin/bash
# Prueba del núcleo de ajustes (shell/prueba-ajustes.qml) sin ventanas y en un HOME vacío: no toca nada del equipo.
cd "$(dirname "$0")/../.." || exit 1
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/.config/irokai"
echo '{"barraAlto": 999, "radio": "x", "panelAnim": "escala", "desconocida": 1}' > "$T/.config/irokai/shell.json"
out="$(env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME -u XDG_DATA_HOME HOME="$T" XDG_RUNTIME_DIR="$T" QT_QPA_PLATFORM=offscreen timeout 30 qs -p shell/prueba-ajustes.qml 2>&1)"
grep -oE '(✔|✘).*|TODO BIEN|FALLOS.*' <<<"$out"
grep -q "TODO BIEN" <<<"$out" || { grep -E 'ERROR|TypeError|ReferenceError' <<<"$out" | head; exit 1; }
python3 -c "import json,sys; d=json.load(open('$T/.config/irokai/shell.json')); assert d['desconocida']==1 and d['barraAlto']==32 and d['dockTam']==46" \
    && echo "✔ shell.json guardado bien" || { echo "✘ shell.json mal guardado"; exit 1; }
# shell.json roto (editado a mano): se guarda una copia intacta antes de que nada lo sobrescriba
T2="$(mktemp -d)"; trap 'rm -rf "$T" "$T2"' EXIT
mkdir -p "$T2/.config/irokai"; printf '{"barraAlto": 40, "widgets": [' > "$T2/.config/irokai/shell.json"
env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME -u XDG_DATA_HOME -u DBUS_SESSION_BUS_ADDRESS HOME="$T2" XDG_RUNTIME_DIR="$T2" \
    QT_QPA_PLATFORM=offscreen timeout 30 qs -p shell/prueba-ajustes.qml >/dev/null 2>&1
c="$(ls "$T2/.config/irokai/"shell.json.roto-* 2>/dev/null | head -1)"
[ -n "$c" ] && [ "$(cat "$c")" = '{"barraAlto": 40, "widgets": [' ] && echo "✔ shell.json roto: copia intacta guardada" \
    || { echo "✘ shell.json roto: no se guardó la copia"; exit 1; }
