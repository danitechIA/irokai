"""En X11 y en GNOME Irokai no puede dibujar paneles: tiene que decirlo, no caerse tres veces."""
import os, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


def motivo(**env):
    r = subprocess.run(["bash", "-c", '. "${1%/lib/*}/share/idioma.sh"; eval "$(sed -n "/^escritorio_imposible()/,/^}/p" "$1")"; escritorio_imposible', "_", str(RAIZ / "lib/irokai/10-desktop.sh")],
                       capture_output=True, text=True, timeout=10, env={"PATH": os.environ["PATH"], **env})
    return r.returncode, r.stdout


class Sesion(unittest.TestCase):
    def test_x11_y_gnome_lo_dicen(self):
        self.assertIn("X11", motivo(XDG_SESSION_TYPE="x11", DISPLAY=":0")[1])
        self.assertIn("GNOME", motivo(XDG_SESSION_TYPE="wayland", WAYLAND_DISPLAY="wayland-0", XDG_CURRENT_DESKTOP="ubuntu:GNOME")[1])

    def test_los_demas_arrancan(self):
        for e in ({}, {"XDG_SESSION_TYPE": "wayland", "WAYLAND_DISPLAY": "wayland-1", "XDG_CURRENT_DESKTOP": "niri"},
                  {"HYPRLAND_INSTANCE_SIGNATURE": "x", "XDG_SESSION_TYPE": "x11"},          # a session type inherited from a tty
                  {"XDG_SESSION_TYPE": "x11", "WAYLAND_DISPLAY": "wayland-1"}):             # nested in an X11 session
            with self.subTest(e):
                self.assertEqual(motivo(**e), (1, ""))

    def test_luz_nocturna_fuera_de_hyprland(self):
        q = (RAIZ / "shell/servicios/Pantalla.qml").read_text()
        self.assertLess(q.index("if (!Escena.hyprland) { calor.poner"), q.index('Hypr.ajustar("decoration:screen_shader", "")'))
        self.assertIn("gammastep", (RAIZ / "share/distro.sh").read_text())


if __name__ == "__main__":
    unittest.main()
