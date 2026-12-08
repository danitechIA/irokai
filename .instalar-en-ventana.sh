#!/bin/sh
# Lo abre el icono «Instalar Irokai» (doble clic): el instalador guiado en una ventana de terminal, sin escribir comandos.
cd "$(dirname "$0")" || exit 1
for t in kitty konsole foot alacritty xterm; do
    command -v "$t" >/dev/null || continue
    case "$t" in
        kitty)     exec kitty --hold --title "Instalar Irokai" bash ./install.sh ;;
        konsole)   exec konsole --hold -e bash ./install.sh ;;
        foot)      exec foot --hold --title "Instalar Irokai" bash ./install.sh ;;
        alacritty) exec alacritty --hold --title "Instalar Irokai" -e bash ./install.sh ;;
        xterm)     exec xterm -hold -T "Instalar Irokai" -e bash ./install.sh ;;
    esac
done
notify-send -a Irokai "No encuentro una terminal" "Abre una terminal en esta carpeta y escribe: ./install.sh" 2>/dev/null
