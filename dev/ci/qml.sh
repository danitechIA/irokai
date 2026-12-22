#!/bin/bash
# Comprueba todos los QML de Irokai Shell con qmllint: falla solo con errores (sintaxis, tipos rotos), no con avisos.
cd "$(dirname "$0")/../../shell" || exit 1
L="$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)"
[ -x "$L" ] || { echo "falta qmllint (qt6-declarative)"; exit 1; }
malos=0
G="$(ls /usr/lib/qt6/qmlcachegen /usr/lib/qt6/libexec/qmlcachegen 2>/dev/null | head -1)"
[ -n "$G" ] || echo "  (sin qmlcachegen: solo qmllint)"
export L G; S="$(mktemp -d)"; export S
# Cada archivo por separado y varios a la vez (QML_TAREAS, 4 por defecto: de uno en uno tardaba minutos)
uno() {
    f="$1"; o="$S/$(printf '%s' "${f#./}" | tr '/' '_')"   # (sin el «./»: «._x.mal» es un archivo oculto y *.mal no lo veía: nada fallaba nunca)
    # «X was not found. Did you add all imports»: un tipo sin su import (p. ej. ClippingRectangle sin Quickshell.Widgets) hace
    # que ese QML no cargue en el escritorio; qmllint lo da solo como aviso [import] (02/12/2026: casi se cuela en Barras.qml)
    out="$("$L" -I /usr/lib/qt6/qml "$f" 2>&1 | grep -E '^Error:|\[(syntax|missing-type|read-only-property|duplicate-property-binding)\]|was not found\. Did you add all imports' | grep -vF '$InProcess$')"   # ($InProcess$: nombre interno de Quickshell, no un tipo que falte)
    [ -n "$out" ] && printf '%s\n' "$out" > "$o.mal"
    # Compilación real (qmlcachegen): ve errores que qmllint deja pasar y que impiden arrancar el escritorio
    # (p. ej. «Property names cannot begin with an upper case letter», 01/12/2026: tumbó Irokai 3 al arrancar)
    if [ -n "$G" ]; then
        out="$("$G" --only-bytecode --resource-path "/irokai/${f#./}" "$f" -o "$o.cpp" 2>&1)"; rc=$?
        if [ "$rc" -ne 0 ] || grep -q "^Error" <<<"$out"; then printf '%s\n' "$out" >> "$o.mal"; [ -s "$o.mal" ] || echo "$f: qmlcachegen falló ($rc)" > "$o.mal"; fi
        rm -f "$o.cpp"
    fi
}
export -f uno
find . -name '*.qml' -print0 | sort -z | xargs -0 -P "${QML_TAREAS:-4}" -I{} bash -c 'uno "$1"' _ {}
for f in "$S"/*.mal; do [ -e "$f" ] && { cat "$f"; malos=$((malos + 1)); }; done
rm -rf "$S"
# Un singleton con el mismo nombre que un componente lo tapa y el escritorio no carga (01/12/2026: servicio «Calendario»
# frente al componente Calendario.qml: «Composite Singleton Type Calendario is not creatable»)
for s in $(awk '/^singleton/{print $2}' servicios/qmldir nucleo/qmldir 2>/dev/null); do
    c="$(find componentes -name "$s.qml" | head -1)"   # (componentes/ se importa sin prefijo en todas partes)
    [ -n "$c" ] && { echo "✘ el singleton $s se llama igual que el componente $c"; malos=$((malos + 1)); }
done
# Una pieza que no está en el qmldir de su carpeta no existe para los demás («FilaAudio is not a type») y qmllint no lo ve
for d in */qmldir; do d="${d%/qmldir}"
    for f in "$d"/*.qml; do grep -q " ${f##*/}\$" "$d/qmldir" || { echo "✘ $f no está en $d/qmldir"; malos=$((malos + 1)); }; done
done
n=$(find . -name '*.qml' | wc -l)
[ "$malos" -eq 0 ] && echo "✔ $n archivos QML sin errores" || { echo "✘ $malos de $n archivos con errores"; exit 1; }
