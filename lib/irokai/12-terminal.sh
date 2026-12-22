# shellcheck shell=bash
# 色界 Irokai CLI module: which terminal opens, and how to ask each one for the same things.
# Sourced by bin/irokai. The choice lives in ~/.config/xdg-terminals.list, the freedesktop file other apps read too
# (Centre → Apps y arranque → Se abre con → Terminal writes it, share/predeterminadas.py).

# <.desktop file>:<program>, best first: the ones that can do everything Irokai asks (class, title, stay open)
TERMINALES=(kitty.desktop:kitty foot.desktop:foot Alacritty.desktop:alacritty com.mitchellh.ghostty.desktop:ghostty org.wezfurlong.wezterm.desktop:wezterm
            org.kde.konsole.desktop:konsole org.gnome.Ptyxis.desktop:ptyxis org.gnome.Terminal.desktop:gnome-terminal xterm.desktop:xterm)
como_instalar() { bash "$SHARE/distro.sh" orden "$@"; }   # "sudo pacman -S x", or what this distro uses
terminal_elegida() { # the program: the chosen one if it is installed, otherwise the first there is
    local l par
    if [ -r "$CFG/xdg-terminals.list" ]; then
        while IFS= read -r l || [ -n "$l" ]; do
            l="${l%%[[:space:]]*}"; l="${l%%:*}"      # "app.desktop:action" is allowed too
            for par in "${TERMINALES[@]}"; do [ "${par%%:*}" = "$l" ] && tiene "${par#*:}" && { echo "${par#*:}"; return 0; }; done
        done < "$CFG/xdg-terminals.list"
    fi
    for par in "${TERMINALES[@]}"; do tiene "${par#*:}" && { echo "${par#*:}"; return 0; }; done
    return 1
}
abrir_terminal() { # abrir_terminal [--clase C] [--titulo T] [--mantener] [-e command args…]: becomes the terminal (exec)
    local clase="" titulo="" queda="" t o=()
    while [ $# -gt 0 ]; do case "$1" in
        --clase) clase="${2:-}"; shift 2 || return 2 ;; --titulo) titulo="${2:-}"; shift 2 || return 2 ;; --mantener) queda=1; shift ;;
        -e|--) shift; break ;; *) break ;;
    esac; done
    t="$(terminal_elegida)" || die "No hay ninguna terminal instalada. Prueba con: $(como_instalar kitty)"
    case "$t" in
        kitty)     o=(${clase:+--class "$clase"} ${titulo:+--title "$titulo"} ${queda:+--hold}) ;;
        foot)      o=(${clase:+--app-id "$clase"} ${titulo:+--title "$titulo"} ${queda:+--hold}) ;;
        alacritty) o=(${clase:+--class "$clase"} ${titulo:+--title "$titulo"} ${queda:+--hold}); [ $# -eq 0 ] || o+=(-e) ;;
        ghostty)   o=(${titulo:+"--title=$titulo"} ${queda:+--wait-after-command=true}); [ $# -eq 0 ] || o+=(-e) ;;   # its class has to look like "a.b.c"
        konsole)   o=(${titulo:+-p "tabtitle=$titulo"} ${queda:+--hold}); [ $# -eq 0 ] || o+=(-e) ;;
        xterm)     o=(${clase:+-class "$clase"} ${titulo:+-T "$titulo"} ${queda:+-hold}); [ $# -eq 0 ] || o+=(-e) ;;
        *)         # these cannot stay open by themselves: the command waits for Enter
                   case "$t" in wezterm) o=(start ${clase:+--class "$clase"}) ;; *) o=(${titulo:+--title "$titulo"}) ;; esac
                   [ $# -eq 0 ] || o+=(--)
                   # shellcheck disable=SC2016
                   [ -z "$queda" ] || [ $# -eq 0 ] || set -- bash -c '"$@"; echo; read -rp "[Enter] " _' _ "$@" ;;
    esac
    # with the desktop on Intel, the terminal stays on Intel; otherwise on NVIDIA
    # shellcheck disable=SC2086
    if escritorio_nvidia; then exec "$t" "${o[@]}" "$@"; else exec $SIN_NVIDIA "$t" "${o[@]}" "$@"; fi
}
lanzadores_irokai() { # Irokai's entries in the app launcher, pointing at the full path of the command (no PATH in some sessions)
    local d="$HOME/.local/share/applications" f b="$HOME/.local/bin/irokai" n
    mkdir -p "$d" || return 1
    for f in "$SHARE"/applications/*.desktop; do
        n="$d/$(basename "$f")"
        sed -e "s|Exec=irokai |Exec=$b |; s|-e irokai |-e $b |" "$f" > "$n.tmp" && { cmp -s "$n.tmp" "$n" && rm -f "$n.tmp" || mv -f "$n.tmp" "$n"; }
    done
    tiene update-desktop-database && update-desktop-database "$d" >/dev/null 2>&1; return 0
}
