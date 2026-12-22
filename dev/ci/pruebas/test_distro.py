"""Distros que no son Arch: familia, orden de instalación y que el instalador no toque nada si falta Quickshell."""
import os, subprocess, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class Distro(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.t = Path(t.name)
        self.stub = self.t / "stub"; self.stub.mkdir(); (self.t / "home").mkdir()

    def os_release(self, texto):
        (self.t / "os-release").write_text(texto)

    def sh(self, codigo, **mas):
        return subprocess.run(["bash", "-c", f'source "{RAIZ}/share/distro.sh"; {codigo}'], capture_output=True, text=True, timeout=30,
                              env={"PATH": f"{self.stub}:/usr/bin:/bin", "HOME": str(self.t / "home"), "IROKAI_OS_RELEASE": str(self.t / "os-release"),
                                   "IROKAI_OSTREE": str(self.t / "ostree"), "IROKAI_MIRRORLIST": str(self.t / "mirrorlist"), **mas})

    def orden(self, nombre, cuerpo):
        p = self.stub / nombre; p.write_text(f"#!/bin/bash\necho \"{nombre} $*\" >> {self.t}/log\n{cuerpo}\n"); p.chmod(0o755)

    def test_familias(self):
        for texto, f, o in (("ID=cachyos\nID_LIKE=arch\n", "arch", "sudo pacman -S foo"), ("ID=fedora\n", "fedora", "sudo dnf install foo"),
                            ('ID=nobara\nID_LIKE="rhel centos fedora"\n', "fedora", "sudo dnf install foo"), ("ID=debian\n", "debian", "sudo apt install foo"),
                            ("ID=linuxmint\nID_LIKE=\"ubuntu debian\"\n", "debian", "sudo apt install foo"),
                            ('ID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"\n', "suse", "sudo zypper install foo"),
                            ('ID="void"\n', "void", "sudo xbps-install -S foo")):
            self.os_release(texto)
            self.assertEqual(self.sh("distro_familia; distro_orden foo").stdout.split("\n")[:2], [f, o], texto)

    def test_consejos_del_diagnostico(self):
        """regresión: el diagnóstico mandaba usar pacman y mkinitcpio también en Fedora, Debian y openSUSE."""
        for texto, a, b in (("ID=fedora\n", "dnf upgrade", "dracut"), ("ID=debian\n", "apt full-upgrade", "update-initramfs"),
                            ('ID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"\n', "zypper dup", "dracut"), ("ID=arch\n", "pacman -Syu", "mkinitcpio"), ("ID=void\n", "xbps-install -Su", "xbps-reconfigure")):
            self.os_release(texto)
            u, i = self.sh("distro_orden_actualizar; distro_orden_arranque").stdout.splitlines()
            self.assertIn(a, u); self.assertIn(b, i)
        t = (RAIZ / "lib/irokai/90-diagnostics.sh").read_text(encoding="utf-8")
        self.assertNotIn("pacman -Syu", t); self.assertNotIn("mkinitcpio", t)

    def test_las_demas_no_oyen_hablar_de_pacman(self):
        """En Gentoo, Alpine o NixOS el diagnóstico aconsejaba «sudo pacman -S …», que allí no existe (22/12/2026)."""
        self.os_release("ID=alpine\n"); os.symlink("/usr/bin/bash", self.stub / "bash"); os.symlink("/usr/bin/id", self.stub / "id")
        r = self.sh("distro_familia; distro_orden foo; distro_orden_actualizar; distro_orden_arranque", PATH=str(self.stub))
        self.assertEqual(r.stdout.split("\n")[0], "otra", r.stderr); self.assertNotIn("pacman", r.stdout); self.assertIn("foo", r.stdout)

    def test_distro_desconocida_dice_que_falta(self):
        """Gentoo, NixOS, Alpine… (22/12/2026): el instalador se negaba. Ahora lista lo que falta y, si no falta nada, sigue."""
        ayudas = 'ok() { echo "OK $*"; }; aviso() { echo "AVISO $*"; }; distro_simbolos() { :; }; '
        self.os_release("ID=gentoo\n")
        for x in "python3 jq curl rsync xz rsvg-convert pgrep fc-list wl-copy notify-send pipewire wireplumber magick niri".split(): self.orden(x, "")
        self.orden("sudo", "exit 1"); self.orden("pacman", "")        # (Gentoo empaqueta pacman: eso no la hace Arch)
        # Quickshell sin dos módulos: se entera de los dos, no solo del primero
        self.orden("quickshell", """for m in QtQuick.Effects Quickshell.Services.Pam; do
            ! grep -qx "import $m" "${@: -1}" || { echo "caused by @shell.qml[3:1]: module \\"$m\\" is not installed"; exit 255; }; done""")
        r = self.sh(ayudas + "distro_instalar; echo sale=$?").stdout
        self.assertIn("· QtQuick.Effects\n", r); self.assertIn("· Quickshell.Services.Pam\n", r); self.assertIn("sale=1", r)
        self.orden("quickshell", "")
        (self.t / "mirrorlist").write_text("Server = x\n"); self.assertEqual(self.sh("distro_familia").stdout, "arch\n"); (self.t / "mirrorlist").unlink()
        r = self.sh(ayudas + "distro_instalar; echo sale=$?").stdout
        self.assertIn("sale=0", r); self.assertIn("niri", r); self.assertNotIn("·", r)
        self.assertNotIn("sudo", (self.t / "log").read_text())       # aquí no se instala nada por su cuenta

    def test_void_enciende_la_sesion(self):
        """Sin dbus ni elogind enlazados en runit no hay sesión, ni apagar ni suspender. Y sin systemd, PipeWire lo arranca Irokai."""
        t = (RAIZ / "share/distro.sh").read_text(encoding="utf-8")
        self.assertIn("for s in dbus elogind polkitd", t); self.assertIn('[ "$fam" != void ] || distro_servicios_void', t)
        self.assertIn("quitar_piezas_ajenas; encender_sonido", (RAIZ / "bin/irokai").read_text(encoding="utf-8"))

    def test_sonido_solo_sin_systemd(self):
        for falla, espera in ((1, ["pipewire", "wireplumber"]), (0, [])):
            with self.subTest(systemd=not falla):
                (self.t / "log").unlink(missing_ok=True)
                self.orden("systemctl", f"exit {falla}"); self.orden("pgrep", "exit 1")
                for x in ("pipewire", "wireplumber"): self.orden(x, "")
                subprocess.run(["bash", "-c", f"""tiene() {{ [ "$1" != pipewire-pulse ]; }}; aparte() {{ "$@"; }}
                    eval "$(sed -n '/^encender_sonido()/,/^}}/p' "{RAIZ}/lib/irokai/10-desktop.sh")"; encender_sonido"""], check=True,
                    env={"PATH": f"{self.stub}:/usr/bin:/bin", "XDG_RUNTIME_DIR": str(self.t)})
                self.assertEqual([l.split()[0] for l in (self.t / "log").read_text().splitlines() if l.split()[0] in ("pipewire", "wireplumber")], espera)

    def test_un_paquete_que_falta_no_para_al_resto(self):
        self.os_release("ID=fedora\n"); self.orden("sudo", '"$@"')
        self.orden("dnf", '[ "$2" != repoquery ] || [ "${@: -1}" = matugen ] || echo "${@: -1}"')
        self.sh("distro_poner fedora kitty matugen fish")
        self.assertIn("dnf install -y kitty fish\n", (self.t / "log").read_text())

    def test_hay_paquete_con_pipefail(self):
        """regresión: con el pipefail del instalador, «apt-cache | grep -q» decía que no existía ningún paquete en Debian."""
        self.orden("apt-cache", "echo 'x:'; echo '  Installed: (none)'; echo '  Candidate: 1.2-3'; for i in $(seq 5000); do echo relleno; done")
        self.assertEqual(self.sh("set -uo pipefail; distro_hay debian fish && echo si").stdout, "si\n")
        self.orden("apt-cache", "echo '  Candidate: (none)'")
        self.assertEqual(self.sh("set -uo pipefail; distro_hay debian fish || echo no").stdout, "no\n")

    def test_uno_que_choca_no_deja_sin_el_resto(self):
        self.orden("sudo", '"$@"'); self.orden("dnf", 'case "$*" in *repoquery*) echo "${@: -1}";; *malo*) exit 1;; esac')
        r = self.sh("distro_poner fedora kitty malo fish")
        self.assertIn("no se pudo: malo", r.stdout); self.assertIn("dnf install -y fish\n", (self.t / "log").read_text())

    def test_opensuse_recortada(self):
        """Con busybox-gawk (openSUSE mínima) fish chocaba y se quedaba sin instalar: se cambia por el normal, y nada más (22/12/2026)."""
        self.orden("sudo", '"$@"'); self.orden("zypper", ":"); self.orden("rpm", '[ "$2" = busybox-gawk ]')
        self.sh("distro_gestor suse fish")
        t = (self.t / "log").read_text()
        self.assertIn("zypper -n install gawk !busybox-gawk", t)
        self.assertNotIn("!busybox-diffutils", t)
        self.assertLess(t.index("!busybox-gawk"), t.index("zypper -n install fish"))

    def test_solo_lectura_no_se_toca(self):
        self.os_release("ID=fedora\n"); (self.t / "ostree").touch(); self.orden("sudo", ":")
        r = self.sh("ok() { :; }; aviso() { :; }; distro_instalar")
        self.assertEqual(r.returncode, 1); self.assertIn("solo lectura", r.stdout); self.assertFalse((self.t / "log").exists())

    def test_sin_quickshell_para_antes_de_tocar(self):
        # PATH without the machine's own quickshell
        self.os_release("ID=ubuntu\nID_LIKE=debian\n"); self.orden("sudo", ":"); self.orden("apt-cache", "echo '  Candidate: (none)'")
        for c in ("bash", "grep", "cat", "tr"):
            os.symlink(f"/usr/bin/{c}", self.stub / c)
        r = self.sh("ok() { :; }; aviso() { :; }; distro_instalar", PATH=str(self.stub))
        self.assertEqual(r.returncode, 1, r.stderr); self.assertIn("no tiene Quickshell", r.stdout)
        self.assertNotIn("install", (self.t / "log").read_text())

    def test_el_repo_de_terceros_se_pregunta(self):
        t = (RAIZ / "share/distro.sh").read_text(encoding="utf-8")
        self.assertRegex(t, r'pregunta_no "¿Añadir ese repositorio de terceros\?" && sudo zypper -n addrepo')

    def test_instalador(self):
        t = (RAIZ / "install.sh").read_text(encoding="utf-8")
        self.assertIn("distro_instalar || {", t); self.assertIn('[ "$SIN_HYPR" = 0 ] && [ ! -f "$CFG/hypr/hyprland.lua" ]', t)


if __name__ == "__main__":
    unittest.main()
