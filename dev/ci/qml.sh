#!/bin/bash
# Comprueba todos los QML de Irokai Shell con qmllint: falla solo con errores (sintaxis, tipos rotos), no con avisos.
cd "$(dirname "$0")/../../shell" || exit 1
L="$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)"
[ -x "$L" ] || { echo "falta qmllint (qt6-declarative)"; exit 1; }
malos=0
while IFS= read -r f; do
    # «X was not found. Did you add all imports»: un tipo sin su import (p. ej. ClippingRectangle sin Quickshell.Widgets) hace
    # que ese QML no cargue en el escritorio; qmllint lo da solo como aviso [import] (02/12/2026: casi se cuela en Barras.qml)
    out="$("$L" -I /usr/lib/qt6/qml "$f" 2>&1 | grep -E '^Error:|\[(syntax|missing-type|read-only-property|duplicate-property-binding)\]|was not found\. Did you add all imports' )"
    [ -n "$out" ] && { echo "$out"; malos=$((malos + 1)); }
done < <(find . -name '*.qml' | sort)
# Compilación real (qmlcachegen): ve errores que qmllint deja pasar y que impiden arrancar el escritorio
# (p. ej. «Property names cannot begin with an upper case letter», 01/12/2026: tumbó Irokai 3 al arrancar)
G="$(ls /usr/lib/qt6/qmlcachegen /usr/lib/qt6/libexec/qmlcachegen 2>/dev/null | head -1)"
if [ -n "$G" ]; then
    S="$(mktemp -d)"
    while IFS= read -r f; do
        out="$("$G" --only-bytecode --resource-path "/irokai/${f#./}" "$f" -o "$S/x.cpp" 2>&1)"; rc=$?
        if [ "$rc" -ne 0 ] || grep -q "^Error" <<<"$out"; then echo "$out"; malos=$((malos + 1)); fi
    done < <(find . -name '*.qml' | sort)
    rm -rf "$S"
else echo "  (sin qmlcachegen: solo qmllint)"; fi
# Un singleton con el mismo nombre que un componente lo tapa y el escritorio no carga (01/12/2026: servicio «Calendario»
# frente al componente Calendario.qml: «Composite Singleton Type Calendario is not creatable»)
for s in $(awk '/^singleton/{print $2}' servicios/qmldir nucleo/qmldir 2>/dev/null); do
    c="$(find componentes -name "$s.qml" | head -1)"   # (componentes/ se importa sin prefijo en todas partes)
    [ -n "$c" ] && { echo "✘ el singleton $s se llama igual que el componente $c"; malos=$((malos + 1)); }
done
n=$(find . -name '*.qml' | wc -l)
[ "$malos" -eq 0 ] && echo "✔ $n archivos QML sin errores" || { echo "✘ $malos de $n archivos con errores"; exit 1; }
