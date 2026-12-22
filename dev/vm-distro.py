#!/usr/bin/env python3
"""Irokai en otras distros, en máquinas virtuales completas (arranque, systemd, sesión y pantalla propias; nada se ve en tu escritorio).

  dev/vm-distro.py instalar fedora|debian|suse          baja la imagen oficial, instala compositores e Irokai con install.sh
  dev/vm-distro.py probar   fedora|debian|suse [sway niri labwc wayfire hyprland]     cada compositor en un arranque limpio
  dev/vm-distro.py orden    fedora|debian|suse 'orden'  una orden suelta en la máquina instalada (no guarda los cambios)

Las teclas entran por el teclado de la máquina virtual y las fotos salen de su pantalla: es lo más parecido a un equipo de verdad.
Todo queda en ~/.cache/irokai-vm (VM_DIR). Hace falta qemu y /dev/kvm; qemu-img, del sistema o en <VM_DIR>/herramientas/usr/bin.
"""
import functools, hashlib, http.server, json, os, re, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAIZ = os.environ.get("VM_DIR", os.path.expanduser("~/.cache/irokai-vm"))
DISTROS = {
    "fedora": dict(url="https://download.fedoraproject.org/pub/fedora/linux/releases/44/Cloud/x86_64/images/Fedora-Cloud-Base-Generic-44-1.7.x86_64.qcow2",
                   sumas="https://download.fedoraproject.org/pub/fedora/linux/releases/44/Cloud/x86_64/images/Fedora-Cloud-44-1.7-x86_64-CHECKSUM",
                   poner="dnf install -y --setopt=install_weak_deps=False", antes="true"),
    "debian": dict(url="https://cloud.debian.org/images/cloud/forky/daily/latest/debian-14-generic-amd64-daily.qcow2",
                   sumas="https://cloud.debian.org/images/cloud/forky/daily/latest/SHA512SUMS",
                   poner="env DEBIAN_FRONTEND=noninteractive apt-get install -y", antes="apt-get update -q"),
    "suse": dict(url="https://download.opensuse.org/tumbleweed/appliances/openSUSE-Tumbleweed-Minimal-VM.x86_64-Cloud.qcow2",
                 sumas="https://download.opensuse.org/tumbleweed/appliances/openSUSE-Tumbleweed-Minimal-VM.x86_64-Cloud.qcow2.sha256",
                 poner="zypper -n install", # (install.sh asks before adding this third-party repository; with --si nobody answers, so the test says yes here)
                 antes="sh -c 'zypper -n addrepo -f https://download.opensuse.org/repositories/home:/AvengeMedia:/danklinux/openSUSE_Tumbleweed/ irokai-quickshell; zypper -n --gpg-auto-import-keys refresh'"),
}
COMPOSITORES = {"sway": "sway", "niri": "niri --session", "labwc": "labwc", "wayfire": "wayfire", "hyprland": "Hyprland"}
QEMU_IMG = shutil.which("qemu-img") or os.path.join(RAIZ, "herramientas/usr/bin/qemu-img")


def imagen(d):
    """The official image, checked against the distro's own checksums."""
    c, carpeta = DISTROS[d], os.path.join(RAIZ, d)
    ruta = os.path.join(carpeta, os.path.basename(c["url"]))
    if os.path.exists(ruta): return ruta
    os.makedirs(carpeta, exist_ok=True)
    print("· bajando", os.path.basename(ruta), flush=True)
    urllib.request.urlretrieve(c["url"], ruta + ".parte")
    sumas = urllib.request.urlopen(c["sumas"], timeout=30).read().decode("utf-8", "replace")
    h = hashlib.new("sha512" if c["sumas"].endswith("SHA512SUMS") else "sha256")
    with open(ruta + ".parte", "rb") as f:
        for trozo in iter(lambda: f.read(1 << 20), b""): h.update(trozo)
    if h.hexdigest() not in sumas: sys.exit("✘ la imagen no coincide con la suma de su distro")
    os.rename(ruta + ".parte", ruta)
    return ruta


def tarjeta():
    """The integrated GPU: niri refuses to draw without one ("software EGL renderers are skipped"). Needs qemu-ui-egl-headless."""
    for n in sorted(os.listdir("/dev/dri")):
        if n.startswith("renderD") and os.path.basename(os.path.realpath(f"/sys/class/drm/{n}/device/driver")) != "nvidia": return "/dev/dri/" + n
    sys.exit("✘ niri necesita una gráfica Intel o AMD en este equipo")


class VM:
    def __init__(self, d, disco, gl=False):
        self.d, self.carpeta = d, os.path.join(RAIZ, d)
        self.tmp = tempfile.mkdtemp(prefix="irokai-vm-")
        clave = os.path.join(self.carpeta, "clave")
        if not os.path.exists(clave): subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "prueba", "-f", clave], check=True)
        semilla = os.path.join(self.tmp, "semilla"); os.mkdir(semilla)
        with open(clave + ".pub") as f: publica = f.read().strip()
        with open(os.path.join(semilla, "user-data"), "w") as f:
            f.write("#cloud-config\nusers:\n  - name: prueba\n    sudo: ALL=(ALL) NOPASSWD:ALL\n    shell: /bin/bash\n    lock_passwd: true\n"
                    f"    ssh_authorized_keys: ['{publica}']\ngrowpart: {{mode: auto, devices: ['/']}}\n")
        with open(os.path.join(semilla, "meta-data"), "w") as f: f.write("instance-id: irokai\nlocal-hostname: irokai-vm\n")
        open(os.path.join(semilla, "vendor-data"), "w").close()
        mudo = type("Mudo", (http.server.SimpleHTTPRequestHandler,), {"log_message": lambda *a: None})
        self.http = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(mudo, directory=semilla))
        threading.Thread(target=self.http.serve_forever, daemon=True).start()
        with socket.socket() as s: s.bind(("127.0.0.1", 0)); self.puerto = s.getsockname()[1]
        self.qmp_ruta = os.path.join(self.tmp, "qmp")
        self.q = subprocess.Popen(["nice", "qemu-system-x86_64", "-enable-kvm", "-cpu", "host", "-smp", os.environ.get("VM_CPUS", "3"), "-m", os.environ.get("VM_MEM", "3072"),
            "-display", f"egl-headless,rendernode={tarjeta()}" if gl else "none", "-vga", "none", "-device", f"virtio-vga{'-gl' if gl else ''},xres=1920,yres=1080", "-device", "virtio-keyboard-pci", "-device", "virtio-tablet-pci",
            "-drive", f"file={disco},if=virtio,discard=unmap", "-nic", f"user,model=virtio,hostfwd=tcp:127.0.0.1:{self.puerto}-:22",
            "-smbios", f"type=1,serial=ds=nocloud;s=http://10.0.2.2:{self.http.server_port}/",
            "-serial", f"file:{self.carpeta}/serie.log", "-monitor", "none", "-qmp", f"unix:{self.qmp_ruta},server=on,wait=off"], stdin=subprocess.DEVNULL, env={**os.environ, "QEMU_MODULE_DIR": os.path.join(RAIZ, "herramientas/usr/lib/qemu")})
        self.ssh_base = ["ssh", "-i", clave, "-p", str(self.puerto), "-o", "IdentitiesOnly=yes", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
                         "-o", "LogLevel=ERROR", "-o", "ConnectTimeout=4", "-F", "none", "prueba@127.0.0.1"]
        fin = time.time() + 150
        while time.time() < fin:
            if self.q.poll() is not None: sys.exit("✘ qemu no arranca")
            if self.ssh("true", t=8)[0] == 0: break
            time.sleep(1)
        else: self.apagar(); sys.exit(f"✘ la máquina no contesta (mira {self.carpeta}/serie.log)")
        self.s = socket.socket(socket.AF_UNIX); self.s.connect(self.qmp_ruta); self.f = self.s.makefile("rw"); self.f.readline(); self.qmp("qmp_capabilities")

    def ssh(self, orden, t=60, entrada=None):
        try: r = subprocess.run(self.ssh_base + [orden], capture_output=True, timeout=t, **({"stdin": entrada} if entrada else {"stdin": subprocess.DEVNULL}))
        except subprocess.TimeoutExpired: return 124, ""
        return r.returncode, (r.stdout + r.stderr).decode("utf-8", "replace").strip()

    def qmp(self, orden, **args):
        self.f.write(json.dumps({"execute": orden, "arguments": args}) + "\n"); self.f.flush()
        while True:
            r = json.loads(self.f.readline())
            if "return" in r or "error" in r: return r

    def tecla(self, combo):
        n = {"super": "meta_l", "ctrl": "ctrl", "shift": "shift", "alt": "alt", "space": "spc", "Escape": "esc", "Return": "ret"}
        self.qmp("send-key", keys=[{"type": "qcode", "data": n.get(k, k)} for k in combo.split("+")], **{"hold-time": 80}); time.sleep(0.25)

    def foto(self, ruta):
        self.qmp("screendump", filename=ruta, format="png")
        if not os.path.exists(ruta):         # with a 3D card there is no picture from outside: from inside, with grim
            r = subprocess.run(self.ssh_base + [ENTORNO + "grim -"], capture_output=True, stdin=subprocess.DEVNULL, timeout=30)
            if r.stdout.startswith(b"\x89PNG"):
                with open(ruta, "wb") as f: f.write(r.stdout)

    def apagar(self, bien=False):
        if bien:
            self.ssh("sync; sudo systemctl poweroff", t=15)
            try: self.q.wait(60)
            except subprocess.TimeoutExpired: pass
        if self.q.poll() is None: self.q.terminate(); self.q.wait(20)
        self.http.shutdown(); shutil.rmtree(self.tmp, ignore_errors=True)


def capa(base, ruta, tam=None):
    subprocess.run([QEMU_IMG, "create", "-q", "-f", "qcow2", "-F", "qcow2", "-b", base, ruta] + ([tam] if tam else []), check=True)


def subir(vm):
    # sin-contador: every test starts from a clean disk, and each one was counted as a new Irokai user
    t = subprocess.Popen(["tar", "-C", REPO, "--exclude=.git", "--exclude=dist", "--exclude=marketing", "-cf", "-", "."], stdout=subprocess.PIPE)
    r = vm.ssh("mkdir -p ~/irokai/.git ~/.local/state/irokai && touch ~/.local/state/irokai/sin-contador && tar -C ~/irokai -xf -", t=120, entrada=t.stdout); t.wait(); return r


def instalar(d):
    c = DISTROS[d]; base = imagen(d); nuevo = os.path.join(RAIZ, d, f"instalada-{int(time.time())}.qcow2")
    capa(base, nuevo, "24G"); vm = VM(d, nuevo); mal = 0; t0 = time.time()
    try:
        vm.ssh("sudo cloud-init status --wait", t=120); print("· arrancada:", vm.ssh(". /etc/os-release; echo $PRETTY_NAME; uname -r")[1].replace("\n", " · "), flush=True)
        vm.ssh("sudo " + c["antes"], t=300); vm.ssh(f"sudo {c['poner']} git tar", t=300)
        for p in COMPOSITORES:           # one by one: whichever the distro doesn't have must not stop the rest
            r, s = vm.ssh(f"sudo {c['poner']} {p}", t=900); print(f"  {'✔' if r == 0 else '–'} paquete {p}" + ("" if r == 0 else ": " + s.splitlines()[-1][:140]), flush=True)
        subir(vm)
        r, s = vm.ssh("cd ~ && bash irokai/install.sh --si", t=1500)
        with open(os.path.join(RAIZ, d, "instalar.log"), "w") as f: f.write(s)
        errores = re.findall(r".*(?:Traceback|command not found|orden no encontrada|syntax error|unbound variable).*", s)
        print(f"  {'✔' if r == 0 else '✘'} install.sh ({int(time.time() - t0)} s en total)", *errores[:6], sep="\n    "); mal = r != 0 or bool(errores)
        print(vm.ssh("~/.local/bin/irokai diagnostico --breve; qs --version")[1])
    finally: vm.apagar(bien=True)
    with open(os.path.join(RAIZ, d, "actual"), "w") as f: f.write(nuevo)
    return mal


# an order given through ssh, as if typed in a terminal of that session (qs only answers for the display it is asked from)
ENTORNO = ('export XDG_RUNTIME_DIR=/run/user/$(id -u) PATH=$HOME/.local/bin:$PATH; export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus; '
           "Q=$(pgrep -o -x 'qs|quickshell') && eval \"$(tr '\\0' '\\n' < /proc/$Q/environ | grep -E '^(WAYLAND_DISPLAY|SWAYSOCK|NIRI_SOCKET|HYPRLAND_[A-Z_]+|LABWC_PID|WAYFIRE_SOCKET|XDG_CURRENT_DESKTOP|XDG_SESSION_TYPE)=[^ ;$]*$' | sed 's/^/export /')\"; ")
ATAJOS = [("super+space", "lanzador"), ("super+m", "centro"), ("super+a", "notificaciones"), ("super+x", "rapidos"),
          ("super+alt+c", "sesion"), ("super+ctrl+n", "fondos"), ("ctrl+shift+Escape", "sistema")]


def probar(d, comp):
    """One clean boot, automatic login on tty1 and the compositor as a user would start it."""
    with open(os.path.join(RAIZ, d, "actual")) as f: base = f.read()
    sal = os.path.join(RAIZ, d, "salida", f"{comp}-{int(time.time())}"); os.makedirs(sal); lineas = []; fallos = 0
    disco = os.path.join(sal, "disco.qcow2"); capa(base, disco); vm = VM(d, disco, gl=comp == "niri")
    def di(bien, texto):
        nonlocal fallos; fallos += not bien; lineas.append(f"  {'✔' if bien else '✘'} {texto}")
    ip = lambda *a: vm.ssh(ENTORNO + "qs -c irokai ipc call " + " ".join(f"'{x}'" for x in a), t=20)[1].splitlines()[-1:]
    def espera(texto, quiere, f, veces=20):
        v = None
        for _ in range(veces):
            v = f()
            if v == quiere: di(True, texto); return True
            time.sleep(0.4)
        di(False, f"{texto}: {str(v)[:160]!r} en vez de {quiere!r}"); return False
    def escena(clave):
        try: return clave(json.loads((ip("pruebaUI", "escena") or ["{}"])[0]))
        except (ValueError, KeyError, IndexError, TypeError) as e: return f"({type(e).__name__})"
    try:
        orden = COMPOSITORES[comp]; bin_ = orden.split()[0]
        if vm.ssh(f"command -v {bin_}")[0]: lineas.append("  – esta distro no trae el compositor"); return lineas, 0
        subir(vm); vm.ssh("P=~/.local/share/irokai/programa; [ ! -d $P ] || rsync -a --delete ~/irokai/ $P/; ~/.local/bin/irokai _post-actualizar 3.0.3 >/dev/null 2>&1; E=~/irokai/share/entrar_tty.sh; bash $E quitar; bash $E activar", t=120)      # this copy's code, also for what is already installed
        if comp != "hyprland": r, s = vm.ssh(ENTORNO + f"irokai compositor preparar {comp}"); di(r == 0, "irokai compositor preparar" + ("" if r == 0 else ": " + s[-200:]))
        if os.environ.get("VM_RASTRO"):      # everything Quickshell and the compositor say to each other, in rastro.log
            vm.ssh("printf '#!/bin/sh\\ncase \"$*\" in *ipc*|*log*) exec /usr/bin/qs \"$@\";; esac\\nWAYLAND_DEBUG=client exec /usr/bin/qs \"$@\" >> ~/rastro.log 2>&1\\n' | sudo tee /usr/local/bin/qs; sudo chmod 755 /usr/local/bin/qs")
        vm.ssh("sudo mkdir -p /etc/systemd/system/getty@tty1.service.d; printf '[Service]\\nExecStart=\\nExecStart=-/sbin/agetty --autologin prueba --noclear tty1 linux\\n' | sudo tee /etc/systemd/system/getty@tty1.service.d/auto.conf; "
               + ("" if comp == "hyprland" else f"printf '[ -f ~/.profile ] && . ~/.profile\\n[ \"$(tty)\" = /dev/tty1 ] && exec {orden} > ~/compositor.log 2>&1\\n' > ~/.bash_profile; ")      # (Hyprland: as the installer left it)
               + "sudo systemctl daemon-reload; sudo systemctl enable getty@tty1; sudo systemctl restart getty@tty1")
        motor = {"labwc": "generico"}.get(comp, comp)
        if not espera("arranca al entrar y reconoce el compositor", motor, lambda: escena(lambda e: e["motor"]), 60):
            lineas.append(vm.ssh("tail -n 15 ~/compositor.log; " + ENTORNO + "qs -c irokai log 2>&1 | tail -n 15", t=20)[1])
        espera("sale la bienvenida la primera vez", "si", lambda: vm.ssh("[ -f ~/.local/state/irokai/.bienvenida-hecha ] && echo si")[1], 60)
        time.sleep(1); vm.foto(f"{sal}/bienvenida.png"); ip("panel", "cerrar"); time.sleep(8); vm.foto(f"{sal}/escritorio.png")
        for t, panel in ATAJOS:
            vm.tecla(t); espera(f"{t} → {panel}", [panel], lambda: ip("panel", "estado"), 12)
            if panel in ("centro", "lanzador"): time.sleep(1); vm.foto(f"{sal}/{panel}.png")
            ip("panel", "cerrar"); time.sleep(0.5)
        vm.ssh(ENTORNO + "(setsid kitty -o confirm_os_window_close=0 -T uno sh -c 'head -n1 > ~/escrito; sleep 300' >/dev/null 2>&1 &)")
        espera("ve una ventana nueva", 1, lambda: escena(lambda e: len(e["v"])), 40)
        vm.ssh(ENTORNO + "notify-send -t 9000 -a Prueba Hola"); espera("recibe los avisos", ["1"], lambda: ip("notificaciones", "cuantas"))
        for t in ("h", "o", "l", "a", "Return"): vm.tecla(t)
        espera("se puede escribir con un aviso delante", "hola", lambda: vm.ssh("cat ~/escrito")[1])
        ip("pruebaUI", "hypr", "irEscritorio", "2", ""); espera("cambia de escritorio", 2, lambda: escena(lambda e: e["m"][0]["a"]))
        ip("pruebaUI", "hypr", "irEscritorio", "1", ""); espera("y vuelve", 1, lambda: escena(lambda e: e["m"][0]["a"]))
        vm.ssh(ENTORNO + "irokai captura pantalla", t=30); espera("guarda una captura", "si", lambda: vm.ssh("find ~ -name 'captura-*.png' -size +2k | grep -q . && echo si")[1])
        vm.foto(f"{sal}/ventana.png")
        r, s = vm.ssh(ENTORNO + "irokai diagnostico --breve", t=40); di(r == 0, "irokai diagnostico" + ("" if r == 0 else ":\n" + s))
        _, reg = vm.ssh(ENTORNO + "qs -c irokai log 2>&1", t=20)
        graves = sorted(set(re.findall(r".*(?:TypeError|ReferenceError|is not a type|Unable to assign).*", reg))); di(not graves, "registro sin errores" + "".join("\n      " + g[:200] for g in graves[:6]))
        vm.tecla("super+l"); espera("super+l bloquea la pantalla", ["bloqueada"], lambda: ip("sesion", "estado")); time.sleep(1.5); vm.foto(f"{sal}/bloqueo.png")
        caidas = vm.ssh("cat ~/.local/state/irokai/escritorio.log 2>/dev/null")[1]; di(not caidas, "el escritorio no se cae" + ("" if not caidas else ":\n" + caidas))
        if caidas:
            with open(f"{sal}/caidas.log", "w") as f:
                f.write(vm.ssh("for d in /run/user/*/quickshell/by-id/*/; do echo \"== $d\"; ls $d; qs log -n $d/log.qslog 2>/dev/null | tail -n 25; done; sudo coredumpctl --no-pager info 2>&1 | head -n 400", t=90)[1])
        # a crash on purpose: the desktop has to come back by itself (Quickshell's error window used to stay there instead)
        vm.ssh("pkill -SEGV -x 'qs|quickshell'"); time.sleep(2); espera("tras una caída vuelve solo", motor, lambda: escena(lambda e: e["motor"]), 40)
        if os.environ.get("VM_RASTRO"):
            with open(f"{sal}/rastro.log", "w") as f: f.write(vm.ssh("cat ~/rastro.log", t=120)[1])
        with open(f"{sal}/registro.log", "w") as f: f.write(reg + "\n=====\n" + vm.ssh("cat ~/compositor.log")[1])
    finally: vm.apagar()
    lineas.append(f"    fotos en {sal}")
    return lineas, fallos


def main(a):
    if len(a) < 2 or a[1] not in DISTROS or a[0] not in ("instalar", "probar", "orden"): sys.exit(__doc__)
    if not os.access("/dev/kvm", os.W_OK): sys.exit("Hace falta /dev/kvm")
    if a[0] == "instalar": return instalar(a[1])
    if a[0] == "orden":
        with open(os.path.join(RAIZ, a[1], "actual")) as f: base = f.read()
        with tempfile.TemporaryDirectory(dir=os.path.join(RAIZ, a[1])) as t:
            capa(base, t + "/d.qcow2"); vm = VM(a[1], t + "/d.qcow2")
            try: r, s = vm.ssh(ENTORNO + a[2], t=600); print(s); return r
            finally: vm.apagar()
    total = 0
    for c in a[2:] or COMPOSITORES:
        lineas, f = probar(a[1], c); total += f; print(f"── {a[1]} · {c}", *lineas, sep="\n", flush=True)
    print("TODO BIEN" if not total else f"✘ {total} fallo(s)"); return total


if __name__ == "__main__": sys.exit(1 if main(sys.argv[1:]) else 0)
