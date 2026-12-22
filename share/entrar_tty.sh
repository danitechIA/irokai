#!/usr/bin/env bash
# 色界 Irokai · equipos sin pantalla de inicio de sesión (Arch mínimo: se entra escribiendo el usuario en una TTY).
# activar: al entrar en la TTY 1, arranca Hyprland con uwsm (sin «exec»: si falla, vuelves a la terminal, sin bucles).
# «-g»: openSUSE without a login screen boots to text (multi-user), and uwsm refused to start waiting for graphical.target.
# quitar: lo deshace (lo usa uninstall.sh). Uso: entrar_tty.sh activar|quitar|hay-pantalla [HOME]
set -uo pipefail
H="${2:-$HOME}"; CFG="${XDG_CONFIG_HOME:-$H/.config}"
FISH="$CFG/fish/conf.d/irokai-tty.fish"; BASH_P="$H/.bash_profile"
INI="# >>> irokai: arrancar el escritorio en la TTY 1 >>>"; FIN="# <<< irokai <<<"
PERFIL='[ -f ~/.profile ] && . ~/.profile'
case "${1:-}" in
  hay-pantalla)   # ¿hay un gestor de inicio de sesión (SDDM, GDM, greetd, plasmalogin…) activado?
    [ -n "${IROKAI_DM:-}" ] && { [ "$IROKAI_DM" = si ]; exit; }
    if command -v systemctl >/dev/null 2>&1; then systemctl is-enabled display-manager.service >/dev/null 2>&1; exit; fi
    # sin systemd (Void: runit): un servicio está activado si está enlazado aquí
    for x in sddm gdm lightdm greetd lxdm ly emptty slim; do [ -e "${IROKAI_RUNIT:-/etc/runit/runsvdir/default}/$x" ] && exit 0; done; exit 1 ;;
  activar)
    mkdir -p "${FISH%/*}"
    cat > "$FISH" <<'F'
# Irokai: arranca el escritorio al entrar en la TTY 1 (lo puso el instalador; borra este archivo para quitarlo)
if status is-login; and test (tty) = /dev/tty1; and not set -q WAYLAND_DISPLAY; and uwsm check may-start -g 0 >/dev/null 2>&1
    uwsm start -g -1 hyprland.desktop
end
F
    if ! grep -qF "$INI" "$BASH_P" 2>/dev/null; then
        # bash reads .bash_profile instead of .profile: without this, a new one hid Debian's (and ~/.local/bin with it)
        [ -e "$BASH_P" ] || [ ! -f "$H/.profile" ] || printf '%s\n' "$PERFIL" > "$BASH_P"
        printf '\n%s\nif [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && uwsm check may-start -g 0 >/dev/null 2>&1; then uwsm start -g -1 hyprland.desktop; fi\n%s\n' "$INI" "$FIN" >> "$BASH_P"
    fi ;;
  quitar)
    rm -f "$FISH"
    [ -f "$BASH_P" ] && sed -i "/^$INI\$/,/^$FIN\$/d" "$BASH_P"
    [ -f "$BASH_P" ] && [ "$(grep -v '^$' "$BASH_P")" = "$PERFIL" ] && rm -f "$BASH_P"; : ;;      # (only what we created)
  *) echo "Uso: entrar_tty.sh activar|quitar|hay-pantalla [HOME]"; exit 2 ;;
esac
