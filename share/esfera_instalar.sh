#!/usr/bin/env bash
# Esfera de música (el visualizador del centro del escritorio): plugin de la comunidad de Noctalia «NCS Visualizer»,
# de BiparJoy, licencia GPL-3.0 (https://github.com/BiparJoy/noctalia-ncs-visualizer). Su programa, aurora-ncs, no se
# puede repartir ya hecho: se descarga su código fuente en una versión fijada (revisada) y se compila aquí, para este
# usuario (~/.local/bin, sin sudo para compilar). Irokai no lo modifica ni lo incluye en su zip.
# Uso: esfera_instalar.sh   → 0 si queda instalada (o ya estaba), 1 si no se pudo (el escritorio usa la bola de anillos)
REPO=https://github.com/BiparJoy/noctalia-ncs-visualizer
VERSION=051fda085f941777e4f5d468b9d84ab03feeb787
command -v aurora-ncs >/dev/null 2>&1 || [ -x "$HOME/.local/bin/aurora-ncs" ] && exit 0
faltan=(); for p in cmake base-devel git qt6-base qt6-declarative layer-shell-qt cava; do pacman -Qq "$p" >/dev/null 2>&1 || faltan+=("$p"); done
no_preguntar=(); [ -t 0 ] || no_preguntar=(-n)   # sin terminal (actualización desde el Centro): sudo no puede pedir contraseña
[ ${#faltan[@]} -eq 0 ] || sudo "${no_preguntar[@]}" pacman -S --needed --noconfirm "${faltan[@]}" >/dev/null 2>&1 || exit 1
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
git clone -q "$REPO" "$t/esfera" && git -C "$t/esfera" checkout -q "$VERSION" || exit 1
estado="${XDG_STATE_HOME:-$HOME/.local/state}/irokai"; mkdir -p "$estado"
( cd "$t/esfera" && ./install.sh > "$estado/esfera-compilar.log" 2>&1 ) || exit 1   # el registro se queda: dice por qué falló
mkdir -p "$HOME/.local/share/irokai"; echo "$VERSION" > "$HOME/.local/share/irokai/esfera-instalada"
