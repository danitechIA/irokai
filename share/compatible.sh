#!/usr/bin/env bash
# 互 Irokai · ¿este equipo puede con Irokai? Se mira ANTES de tocar nada (install.sh) y con «irokai compatible».
# Salida: 0 todo bien · 1 solo avisos · 2 algo impide usarlo (el instalador pide confirmación expresa).
# Uso: compatible.sh [carpeta donde se instala]
DESTINO="${1:-$HOME}"; MIN_GB=3; res=0
source "$(dirname "$(readlink -f "$0")")/idioma.sh"
bien()  { echo "   ✔ $(t "$@")"; }
ojo()   { echo "   ! $(t "$@")"; [ "$res" -ge 1 ] || res=1; }
grave() { echo "   ✘ $(t "$@")"; res=2; }

# Gráfica: los drivers actuales de NVIDIA ya no cubren Kepler ni anteriores (GeForce 100-700 y 8000/9000); 745 y 750 son Maxwell
# Sin «lspci»: lee el espacio PCI de cada tarjeta y saca a la NVIDIA de su reposo. Se usan los ids de /sys
# (clase 0x03xxxx = gráfica) y el nombre de la base pci.ids, igual que gpu_nombre en bin/irokai.
gpus_sys() {
    local d c v i
    for d in "${IROKAI_PCI:-/sys/bus/pci/devices}"/*; do
        c="$(cat "$d/class" 2>/dev/null)"; [[ "$c" == 0x03* ]] || continue
        v="$(cat "$d/vendor" 2>/dev/null)"; v="${v#0x}"; i="$(cat "$d/device" 2>/dev/null)"; i="${i#0x}"
        awk -v v="$v" -v i="$i" '/^[0-9a-f]{4} /{ven=($1==v); if(ven){vn=$0; sub(/^[0-9a-f]{4}[ \t]+/, "", vn)}; next}
            ven && $0 ~ "^\t"i" " {sub(/^\t[0-9a-f]{4}  /,""); print "Display controller: " vn " " $0; f=1; exit}
            END{ if(!f) print "Display controller: " (v=="10de" ? "NVIDIA" : "id " v) }' "${IROKAI_PCIIDS:-/usr/share/hwdata/pci.ids}" 2>/dev/null
    done
}
if [ -d "${IROKAI_PCI:-/sys/bus/pci/devices}" ]; then
    gpus=$(gpus_sys)
    viejas=$(grep -i nvidia <<<"$gpus" | grep -E "GeForce (GT[SX]? |GTX )?([1-7][0-9]{2}M?|[89][0-9]{3}[A-Z]*)\b" | grep -vE "GeForce GTX 7(45|50)")
    otras=$(grep -vi nvidia <<<"$gpus" | grep -c .)
    if [ -n "$viejas" ] && [ "$otras" = 0 ]; then
        grave "Tu única gráfica es una NVIDIA antigua, y Hyprland puede no arrancar con ella: {}" "${viejas##*: }"
    elif [ -n "$viejas" ]; then
        ojo "Tu NVIDIA es antigua y no se usará: el escritorio irá en la otra gráfica."
    elif [ -n "$gpus" ]; then bien "Gráfica compatible"
    fi
fi

# Máquina virtual: Hyprland necesita aceleración 3D
# Un contenedor no es un equipo donde se vaya a usar el escritorio (la CI instala en uno, dentro de una VM de la nube)
virt=""; systemd-detect-virt -q --container 2>/dev/null || virt=$(systemd-detect-virt --vm 2>/dev/null)
if [ -n "$virt" ] && [ "$virt" != none ]; then
    if ls "${IROKAI_DRI:-/dev/dri}"/renderD* >/dev/null 2>&1; then
        ojo "Estás en una máquina virtual ({}): Hyprland necesita tener activada la aceleración 3D." "$virt"
    else
        grave "Máquina virtual ({}) sin aceleración 3D: Hyprland no arrancará. Actívala en los ajustes de la máquina." "$virt"
    fi
fi

# Espacio libre
libre=$(df -Pk "$DESTINO" 2>/dev/null | awk 'NR==2{print int($4/1048576)}')
if [ -n "$libre" ]; then
    if [ "$libre" -lt "$MIN_GB" ]; then grave "Solo quedan {} GB libres y hacen falta al menos {} GB." "$libre" "$MIN_GB"
    else bien "Espacio libre: {} GB" "$libre"; fi
fi

# Sin vuelta atrás no se impide nada, pero mejor saberlo antes
[ "$(findmnt -no FSTYPE / 2>/dev/null)" = btrfs ] || ojo "Tu disco no usa Btrfs: si una actualización del sistema falla, no habrá instantánea para volver atrás."
exit "$res"
