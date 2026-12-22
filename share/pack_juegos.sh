#!/usr/bin/env bash
# 色界 Irokai · pack de juegos (opcional): Steam, Lutris, Heroic, MangoHud, GameMode, gamescope y Wine.
# Lo ofrece install.sh y también «irokai juegos instalar». Necesita sudo (pide la contraseña).
# En CachyOS usa su meta-paquete de juegos (Proton y Wine optimizados); en Arch/EndeavourOS, los de los repositorios.
# Solo instala lo que existe en los repositorios de ESTA distro (si falta uno, «pacman -S» cancelaría todo).
set -u
if ! command -v pacman >/dev/null; then   # Fedora, Debian y openSUSE: cada una con sus nombres y repositorios
    echo "  ✘ El pack de juegos es solo para Arch y CachyOS. Aquí instala Steam, Lutris, MangoHud y GameMode desde la tienda de tu distro."
    exit 1
fi
PAQ=(steam lutris heroic-games-launcher-bin gamemode lib32-gamemode mangohud lib32-mangohud gamescope goverlay protonup-qt winetricks)
LANG=C pacman -Si cachyos-gaming-meta >/dev/null 2>&1 && PAQ+=(cachyos-gaming-meta) || PAQ+=(wine-staging)

if ! grep -q '^\[multilib\]' "${IROKAI_PACMAN_CONF:-/etc/pacman.conf}"; then
    echo "  ✘ Falta el repositorio «multilib» (los juegos de 32 bits y Steam lo necesitan)."
    echo "    Quita el # de las líneas [multilib] e Include en /etc/pacman.conf, ejecuta «sudo pacman -Sy» y vuelve a probar."
    exit 1
fi
# Con el sistema sin actualizar, la lista de paquetes está desfasada: los espejos ya no tienen esas versiones (404) y
# las firmas no cuadran, y «pacman -S» cancela todo (pasó el 09/11). En Arch no se instala nada sin -Syu:
# se actualiza el sistema primero con la actualización segura de Irokai (instantánea + retención de Hyprland/Noctalia).
if [ -z "${IROKAI_PACK_SIN_ACTUALIZAR:-}" ] && command -v checkupdates >/dev/null && [ -n "$(checkupdates 2>/dev/null)" ]; then
    echo "  Primero se actualiza el sistema (hay actualizaciones pendientes y sin ellas no se puede instalar nada nuevo)…"
    "${IROKAI_BIN:-irokai}" actualizar || { echo "  ✘ No se pudo actualizar el sistema. Prueba otra vez o pide ayuda con «irokai soporte»."; exit 1; }
fi
hay=(); no=()
for p in "${PAQ[@]}"; do
    pacman -Qq "$p" >/dev/null 2>&1 && continue
    if pacman -Si "$p" >/dev/null 2>&1; then hay+=("$p"); else no+=("$p"); fi
done
[ ${#no[@]} -eq 0 ] || echo "  · No están en tus repositorios (se omiten): ${no[*]}"
if [ ${#hay[@]} -eq 0 ]; then echo "  ✔ El pack de juegos ya estaba instalado"; exit 0; fi
echo "  Se instalan: ${hay[*]}"
# 2.º intento: un espejo que falla a veces (pasó con mirror5.krfoss.org: «Maximum file size exceeded»)
sudo pacman -S --needed --noconfirm "${hay[@]}" || sudo pacman -S --needed --noconfirm "${hay[@]}" || { echo "  ✘ No se pudo instalar todo. Prueba otra vez o pide ayuda con «irokai soporte»."; exit 1; }
systemctl --user enable --now gamemoded.service >/dev/null 2>&1 || true
echo "  ✔ Pack de juegos listo. Al abrir un juego, Irokai pasa solo a modo juego (Super+G para hacerlo a mano)."
