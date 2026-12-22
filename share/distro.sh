#!/usr/bin/env bash
# 色界 Irokai · distros that are not Arch: Fedora, Debian/Ubuntu, openSUSE and Void (experimental).
# Sourced by install.sh and bin/irokai (only defines functions), or run: distro.sh familia|orden <packages>|actualizar
# Arch and CachyOS keep their own path in install.sh (pacman + AUR).

# the helpers of install.sh, for when this file is run or sourced on its own
_aqui="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}"   # its folder, with no external commands
declare -F t >/dev/null || source "${_aqui:-./}idioma.sh"
declare -F di >/dev/null || di() { echo "   $(t "$@")"; }

distro_familia() { # arch | fedora | debian | suse | void | otra
    local f="${IROKAI_OS_RELEASE:-/etc/os-release}" ids
    [ -r "$f" ] || f=/usr/lib/os-release
    ids=" $(. "$f" 2>/dev/null; echo "${ID:-} ${ID_LIKE:-}") "
    case "$ids" in
        *" arch "*|*" cachyos "*|*" archlinux "*) echo arch ;;
        *" fedora "*|*" rhel "*) echo fedora ;;
        *" debian "*|*" ubuntu "*) echo debian ;;
        *suse*) echo suse ;;
        *" void "*) echo void ;;
        *) # an Arch relative that does not say so; pacman alone proves nothing (Gentoo, Fedora and others package it)
           if command -v pacman >/dev/null 2>&1 && [ -s "${IROKAI_MIRRORLIST:-/etc/pacman.d/mirrorlist}" ]; then echo arch; else echo otra; fi ;;
    esac
}
distro_teclado() { # the keyboard this system uses (es, us, es,us…), or nothing. Debian answers "(unset)" and keeps it in its own file
    local d r='^[a-z]{2,}(,[a-z]{2,})*$'
    d="$(LC_ALL=C localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *//p')"
    [[ "$d" =~ $r ]] || d="$(sed -n 's/^XKBLAYOUT="\{0,1\}\([a-z,]*\)"\{0,1\}$/\1/p' "${IROKAI_TECLADO:-/etc/default/keyboard}" 2>/dev/null | tail -1)"
    [[ "$d" =~ $r ]] && echo "$d"; return 0
}
distro_inmutable() { [ -e "${IROKAI_OSTREE:-/run/ostree-booted}" ]; }   # Silverblue, Bazzite…: dnf install does not work there

distro_orden() { # the command that installs packages here (to show it to the user)
    case "$(distro_familia)" in
        # (the text recognition languages have another name in each one)
        fedora) echo "sudo dnf install ${*//tesseract-data-/tesseract-langpack-}" ;; debian) echo "sudo apt install ${*//tesseract-data-/tesseract-ocr-}" ;; suse) echo "sudo zypper install $*" ;; void) echo "sudo xbps-install -S $*" ;;
        otra) t "instala con el gestor de tu sistema: {}" "$*"; echo ;;      # (Gentoo, Alpine, NixOS…: "sudo pacman" is no use there)
        *) echo "sudo pacman -S $*" ;;
    esac
}
distro_orden_actualizar() { # the command that updates the whole system here (to show it)
    case "$(distro_familia)" in
        fedora) echo "sudo dnf upgrade --refresh" ;; debian) echo "sudo apt update && sudo apt full-upgrade" ;; suse) echo "sudo zypper dup" ;; void) echo "sudo xbps-install -Su" ;;
        otra) t "actualiza con el gestor de tu sistema"; echo ;; *) echo "sudo pacman -Syu" ;;
    esac
}
distro_orden_arranque() { # the command that rebuilds the boot image here (after a change in /etc/modprobe.d)
    case "$(distro_familia)" in
        fedora|suse) echo "sudo dracut --force --regenerate-all" ;; debian) echo "sudo update-initramfs -u" ;; void) echo "sudo xbps-reconfigure -fa" ;;
        otra) t "regenera el arranque con la herramienta de tu sistema"; echo ;;
        *) if command -v limine-mkinitcpio >/dev/null; then echo "sudo limine-mkinitcpio"; else echo "sudo mkinitcpio -P"; fi ;;
    esac
}
distro_hay() { # is this package in the enabled repositories?
    case "$1" in
        fedora) [ -n "$(dnf -q repoquery --qf '%{name}\n' "$2" 2>/dev/null)" ] ;;
        debian) [[ "$(LC_ALL=C apt-cache policy "$2" 2>/dev/null)" == *"Candidate: "[!\(]* ]] ;;   # no "| grep -q": with pipefail it fails at random
        suse)   zypper -n -q se -x -t package "$2" >/dev/null 2>&1 ;;
        void)   xbps-query -R -p pkgver "$2" >/dev/null 2>&1 ;;
    esac
}
distro_poner() { # installs what it can: one missing package must not stop the rest
    local fam="$1" p hay=(); shift
    for p in "$@"; do distro_hay "$fam" "$p" && hay+=("$p"); done
    [ ${#hay[@]} -gt 0 ] || return 0
    distro_gestor "$fam" "${hay[@]}" && return 0
    # one of them clashes with something: one by one, so that only that one is left out
    local mal=0; for p in "${hay[@]}"; do distro_gestor "$fam" "$p" >/dev/null 2>&1 || { di "· no se pudo: {}" "$p"; mal=1; }; done; return "$mal"
}
suse_sin_busybox() { # minimal openSUSE images carry busybox-gawk and busybox-diffutils: they clash with the real ones, and fish (which needs awk) was left out
    local p; for p in gawk diffutils; do
        rpm -q "busybox-$p" >/dev/null 2>&1 && sudo zypper -n install "$p" "!busybox-$p"
    done; return 0
}
distro_gestor() {
    local fam="$1"; shift
    case "$fam" in
        fedora) sudo dnf install -y "$@" ;;
        debian) sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" ;;
        suse)   suse_sin_busybox; sudo zypper -n install "$@" ;;
        void)   sudo xbps-install -y "$@" ;;
    esac
}
distro_refrescar() { case "$1" in debian) sudo apt-get update -q ;; suse) sudo zypper -n -q refresh ;;
    void) sudo xbps-install -S && sudo xbps-install -yu xbps ;; esac; }      # (an old xbps refuses to install anything else)

# Without these the desktop does not start
distro_esenciales() {
    case "$1" in
        fedora) echo quickshell qt6-qtsvg python3 python3-pillow ImageMagick librsvg2-tools xz rsync jq curl procps-ng fontconfig wl-clipboard libnotify pipewire wireplumber ;;
        # Debian splits the QML modules, and quickshell does not pull them or the Wayland plugin
        debian) echo quickshell qt6-wayland qt6-svg-plugins qml6-module-qtquick-effects qml6-module-qtquick-layouts qml6-module-qtquick-shapes qml6-module-qtquick-controls \
                     qml6-module-qtquick-window qml6-module-qt-labs-folderlistmodel python3 python3-pil imagemagick librsvg2-bin xz-utils rsync jq curl procps fontconfig wl-clipboard libnotify-bin pipewire wireplumber ;;
        suse)   echo quickshell qt6-wayland qt6-declarative-imports python3 python3-Pillow ImageMagick rsvg-convert xz rsync jq curl procps fontconfig wl-clipboard libnotify-tools pipewire wireplumber ;;
        # (no systemd: elogind for the session; the graphics drivers are not pulled by anything)
        void)   echo quickshell qt6-wayland qt6-declarative qt6-svg qt6-imageformats python3 python3-Pillow ImageMagick librsvg-utils xz rsync jq curl procps-ng fontconfig wl-clipboard libnotify pipewire wireplumber \
                     dbus elogind polkit mesa-dri ;;
    esac
}
# The rest of what Irokai uses. What a distro does not package is left out (matugen, hyprpicker, yazi…)
distro_extras() {
    echo diffutils kitty fish starship fastfetch fzf mpv mpvpaper grim slurp wf-recorder wtype brightnessctl playerctl pavucontrol cava btop bat eza zoxide micro matugen hyprpicker uwsm \
         gamemode papirus-icon-theme translate-shell power-profiles-daemon xdg-user-dirs xdg-desktop-portal-gtk gammastep adw-gtk3-theme adw-gtk-theme
    case "$1" in
        fedora) echo ffmpeg-free fd-find libqalculate tesseract tesseract-langpack-spa rsms-inter-fonts google-noto-sans-cjk-fonts google-noto-color-emoji-fonts ;;
        debian) echo ffmpeg fd-find qalc tesseract-ocr tesseract-ocr-spa fonts-inter fonts-noto-cjk fonts-noto-color-emoji ;;
        suse)   echo ffmpeg fd qalculate tesseract-ocr inter-fonts google-noto-sans-cjk-fonts google-noto-coloremoji-fonts ;;
        void)   echo ffmpeg6 fish-shell fd libqalculate tesseract-ocr tesseract-ocr-spa font-inter noto-fonts-cjk-sans noto-fonts-emoji nerd-fonts-symbols-ttf upower bluez ;;
    esac
}
COMPOSITORES=(Hyprland niri sway labwc wayfire)
distro_compositores() { local c; for c in "${COMPOSITORES[@]}"; do command -v "$c" >/dev/null 2>&1 && echo "${c,,}"; done; return 0; }

# Icon font: most distros do not package it. Nerd Fonts' own release (MIT), pinned by its hash.
SIMBOLOS_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/NerdFontsSymbolsOnly.tar.xz"
SIMBOLOS_SHA="7f8c090da3b0eaa7108646bf34cbbb6ed13d5358a72460522108b06c7ecd716a"
distro_simbolos() {
    [ -z "$(fc-list "Symbols Nerd Font" family 2>/dev/null)" ] || return 0
    local t d="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/irokai"; t="$(mktemp -d)" || return 1
    if curl -fsSL --max-time 120 "$SIMBOLOS_URL" -o "$t/s.tar.xz" && echo "$SIMBOLOS_SHA  $t/s.tar.xz" | sha256sum -c --status \
        && mkdir -p "$d" && tar xJf "$t/s.tar.xz" -C "$t" SymbolsNerdFont-Regular.ttf SymbolsNerdFontMono-Regular.ttf LICENSE; then
        cp "$t"/Symbols*.ttf "$d/"; cp "$t/LICENSE" "$d/NerdFonts-LICENSE.txt"; rm -rf "$t"; fc-cache -f "$d" >/dev/null 2>&1; return 0
    fi
    rm -rf "$t"; return 1
}

distro_actualizar() { # system update with this distro's own tool
    case "$(distro_familia)" in
        fedora) sudo dnf upgrade --refresh ;;
        debian) sudo apt-get update && sudo apt-get full-upgrade ;;
        suse)   if grep -qi tumbleweed "${IROKAI_OS_RELEASE:-/etc/os-release}"; then sudo zypper dup; else sudo zypper update; fi ;;
        void)   sudo xbps-install -Su ;;
        *) return 1 ;;
    esac
}

# runit: a service is on when it is linked in /var/service. Without dbus and elogind there is no session, power off or suspend
distro_servicios_void() {
    local s; for s in dbus elogind polkitd; do
        [ ! -d "/etc/sv/$s" ] || [ -e "/var/service/$s" ] || [ -e "/etc/runit/runsvdir/default/$s" ] || sudo ln -s "/etc/sv/$s" /etc/runit/runsvdir/default/
    done
}

# Any other distro (Gentoo, NixOS, Alpine…): the user installs the programs with their own tool and Irokai does the rest.
# Says which ones are missing, by the name of the program, not of a package: every distro calls it something else
distro_faltan() {
    local p; for p in quickshell python3 jq curl rsync xz rsvg-convert pgrep fc-list wl-copy notify-send pipewire wireplumber; do command -v "$p" >/dev/null 2>&1 || echo "$p"; done
    command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1 || echo "magick (ImageMagick)"
    [ -n "$(distro_compositores)" ] || echo "Hyprland | niri | sway | labwc | wayfire"
}
# Qt and Quickshell modules can be packaged apart or left out when building: it loads them all with no screen.
# Each try names one missing module; without it, again
distro_faltan_modulos() {
    local d mods m r; d="$(mktemp -d)" || return 0
    mods="QtQuick.Controls QtQuick.Effects QtQuick.Layouts QtQuick.Shapes Qt.labs.folderlistmodel Quickshell.Io Quickshell.Wayland Quickshell.Widgets Quickshell.Bluetooth Quickshell.Services.Mpris
          Quickshell.Services.Notifications Quickshell.Services.Pam Quickshell.Services.Pipewire Quickshell.Services.SystemTray Quickshell.Services.UPower"
    while [ -n "$mods" ]; do
        { echo "import QtQuick"; echo "import Quickshell"; for m in $mods; do echo "import $m"; done; echo 'ShellRoot { }'; } > "$d/shell.qml"
        r="$(XDG_RUNTIME_DIR="$d" QT_QPA_PLATFORM=offscreen timeout 5 quickshell -p "$d/shell.qml" 2>&1 | sed -n 's/.*module "\([A-Za-z.]*\)" is not installed.*/\1/p' | head -1)"
        [ -n "$r" ] || break
        echo "$r"; mods="$(for m in $mods; do [ "$m" = "$r" ] || echo "$m"; done)"
        [[ "$r" == *.* ]] || break      # (QtQuick or Quickshell itself: nothing else will load)
    done
    rm -rf "$d"
}
distro_a_mano() {
    local f; f="$(distro_faltan)"
    [ -n "$f" ] || f="$(distro_faltan_modulos)"
    if [ -n "$f" ]; then
        di "Irokai no conoce el gestor de paquetes de tu distro. Instala tú esto y vuelve a ejecutar el instalador:"
        sed 's/^/     · /' <<<"$f"; return 1
    fi
    ok "Quickshell y lo imprescindible"
    distro_simbolos && ok "fuente de los iconos" || aviso "No se pudo instalar la fuente de los iconos y verás cuadrados: con conexión, repite «bash {}/share/distro.sh simbolos»" "$IROKAI"
    ok "compositor: {}" "$(distro_compositores | tr '\n' ' ')"
}

SUSE_REPO="https://download.opensuse.org/repositories/home:/AvengeMedia:/danklinux/openSUSE_Tumbleweed/"
# distro_instalar <yes=1>: uses the helpers of install.sh (ok, aviso, pregunta_no). 1 = cannot go on, and nothing else is touched
distro_instalar() {
    local fam c; fam="$(distro_familia)"
    distro_inmutable && { di "Tu sistema es de solo lectura (tipo Silverblue o Bazzite): Irokai todavía no se instala ahí."; return 1; }
    [ "$fam" != otra ] || { distro_a_mano; return; }
    distro_refrescar "$fam" >/dev/null 2>&1
    if ! command -v quickshell >/dev/null 2>&1 && ! distro_hay "$fam" quickshell; then
        if [ "$fam" = suse ] && grep -qi tumbleweed "${IROKAI_OS_RELEASE:-/etc/os-release}"; then
            di "openSUSE no trae Quickshell. Lo empaqueta un tercero en el Open Build Service: {}" "$SUSE_REPO"
            pregunta_no "¿Añadir ese repositorio de terceros?" && sudo zypper -n addrepo -f "$SUSE_REPO" irokai-quickshell && sudo zypper refresh irokai-quickshell
        fi
        distro_hay "$fam" quickshell || { di "Tu versión de la distro no tiene Quickshell en sus repositorios, y sin él no hay Irokai."
            di "Lo traen: Fedora 44 o más nueva, y Debian testing y sid (en Debian 13, activando backports)."; return 1; }
    fi
    # shellcheck disable=SC2046
    distro_poner "$fam" $(distro_esenciales "$fam"); command -v quickshell >/dev/null 2>&1 || { di "No se pudo instalar Quickshell."; return 1; }
    ok "Quickshell y lo imprescindible"
    [ "$fam" != void ] || distro_servicios_void
    # shellcheck disable=SC2046
    distro_poner "$fam" $(distro_extras "$fam") || aviso "Algún programa opcional no se pudo instalar; el escritorio funciona sin él"
    distro_simbolos && ok "fuente de los iconos" || aviso "No se pudo instalar la fuente de los iconos y verás cuadrados: con conexión, repite «bash {}/share/distro.sh simbolos»" "$IROKAI"
    if [ -z "$(distro_compositores)" ]; then
        for c in hyprland niri sway; do distro_hay "$fam" "$c" && { distro_poner "$fam" "$c"; break; }; done
        [ -n "$(distro_compositores)" ] || { di "No hay ningún compositor compatible (Hyprland, niri, sway, labwc o Wayfire)."; return 1; }
    fi
    ok "compositor: {}" "$(distro_compositores | tr '\n' ' ')"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    case "${1:-}" in
        familia) distro_familia ;; orden) shift; distro_orden "$@" ;; orden-actualizar) distro_orden_actualizar ;; orden-arranque) distro_orden_arranque ;; actualizar) distro_actualizar ;; simbolos) distro_simbolos ;; compositores) distro_compositores ;;
        *) echo "Uso: distro.sh familia | orden <paquetes> | actualizar | simbolos | compositores"; exit 2 ;;
    esac
fi
