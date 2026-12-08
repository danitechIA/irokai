#!/usr/bin/env bash
# Máquina virtual Arch para probar Irokai EN MARCHA (Hyprland + Irokai Shell de verdad, sin pantalla física).
# Arranca la imagen cloud oficial de Arch con QEMU/KVM, le pasa el repo en un disco ISO, y dentro:
# instala los paquetes y ejecuta dev/ci/en-marcha.sh. La gráfica es virtio-gpu (como la prueba del propio Hyprland):
# da una pantalla y un render node, y Mesa dibuja por software.
# El resultado sale por el puerto serie. Uso (en Ubuntu/CI, con KVM): dev/ci/vm.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
W="${VM_DIR:-$(mktemp -d)}"; mkdir -p "$W"; cd "$W"
IMG=https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2

[ -f arch.qcow2 ] || curl -fsSL -o arch.qcow2 "$IMG"
qemu-img resize -q arch.qcow2 +8G

# el repo, en un disco aparte
mkdir -p datos && tar -C "$REPO" --exclude=.git --exclude=dist -cf datos/irokai.tar .
genisoimage -quiet -V DATOS -r -J -o datos.iso datos

cat > user-data <<'EOF'
#cloud-config
users:
  - name: prueba
    groups: [video, wheel]
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
runcmd:
  - |
    exec > /dev/ttyS0 2>&1
    echo "IROKAI-VM: arrancada"
    pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1
    for i in 1 2 3; do pacman -Syu --noconfirm --needed --ignore linux,linux-firmware git python imagemagick librsvg ffmpeg hyprland noctalia quickshell matugen inter-font cava wl-clipboard libnotify slurp python-gobject ttf-nerd-fonts-symbols papirus-icon-theme wtype greetd seatd polkit mesa kitty fish fastfetch which ttf-dejavu wf-recorder base-devel grim xdg-user-dirs rsync adobe-source-han-sans-jp-fonts adobe-source-han-serif-jp-fonts >/var/log/pac.log 2>&1 && break; [ $i = 3 ] && { echo "IROKAI-VM: fallo pacman"; tail -20 /var/log/pac.log; }; sleep 30; done
    echo "IROKAI-VM: Hyprland $(pacman -Q hyprland) · Quickshell $(pacman -Q quickshell) · Noctalia $(pacman -Q noctalia)"
    # (sin actualizar el kernel: borraría los módulos del que está en marcha, como el de la carpeta compartida 9p)
    # mpvpaper solo está en AUR en Arch: se compila como lo haría un cliente (el instalador usa paru)
    su prueba -c 'cd /tmp && git clone -q --depth 1 https://aur.archlinux.org/mpvpaper.git && cd mpvpaper && makepkg -si --noconfirm' >/var/log/mpvpaper.log 2>&1 && echo "IROKAI-VM: mpvpaper de AUR" || { echo "IROKAI-VM: fallo mpvpaper"; tail -5 /var/log/mpvpaper.log; }
    ls -la /dev/dri
    groupadd -f seat; usermod -aG seat,video prueba
    seatd -g seat >/var/log/seatd.log 2>&1 &
    mkdir -p /mnt/datos && mount -o ro /dev/sr1 /mnt/datos 2>/dev/null || mount -o ro LABEL=DATOS /mnt/datos
    mkdir -p /home/prueba/irokai && tar -C /home/prueba/irokai -xf /mnt/datos/irokai.tar && chown -R prueba /home/prueba/irokai
    mkdir -p /home/prueba/irokai/.git   # copia de desarrollo: IROKAI_PRUEBAS solo vale con .git (el zip de los clientes no lo lleva)
    U=$(id -u prueba); mkdir -p /run/user/$U && chown prueba /run/user/$U && chmod 700 /run/user/$U
    su prueba -c 'XDG_RUNTIME_DIR=/run/user/$(id -u) SALIDA=/home/prueba/salida bash /home/prueba/irokai/dev/ci/en-marcha.sh'; echo "IROKAI-VM: resultado $?"
    # capturas y registros fuera de la VM (carpeta compartida 9p; la escribe root)
    modprobe 9pnet_virtio 2>/dev/null; modprobe 9p 2>/dev/null
    mkdir -p /mnt/salida && mount -t 9p -o trans=virtio,version=9p2000.L salida /mnt/salida && cp -r /home/prueba/salida/. /mnt/salida/ && echo "IROKAI-VM: salida copiada"
    sync
    poweroff
EOF
printf 'instance-id: irokai\nlocal-hostname: irokai-ci\n' > meta-data
cloud-localds seed.iso user-data meta-data

KVM=(); [ -w /dev/kvm ] && KVM=(-enable-kvm -cpu host)
mkdir -p salida   # capturas y registros de la VM (carpeta compartida 9p)
timeout "${VM_TIMEOUT:-1500}" qemu-system-x86_64 "${KVM[@]}" -m 4096 -smp 2 -nographic -no-reboot -vga none -device virtio-gpu-pci \
    -drive file=arch.qcow2,if=virtio -drive file=seed.iso,media=cdrom -drive file=datos.iso,media=cdrom \
    -virtfs local,path="$W/salida",mount_tag=salida,security_model=none \
    -nic user,model=virtio -serial file:serie.log -monitor none -display none >/dev/null 2>&1 || true

grep -a "IROKAI-VM\|  ✔\|  ✘\|  · \|── \|Resultado\|✔ Irokai\|✘ [0-9]" serie.log || tail -50 serie.log
cp serie.log salida/ 2>/dev/null
echo "Capturas: $(ls salida/capturas 2>/dev/null | tr '\n' ' ')"
grep -aq "IROKAI-VM: resultado 0" serie.log
