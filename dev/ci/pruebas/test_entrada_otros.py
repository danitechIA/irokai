"""Al entrar en sway, niri, labwc o Wayfire también se hace lo de cada inicio de sesión (visto en máquinas virtuales, 22/12/2026)."""
import os, socket, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(R / "share"))


class Entrada(unittest.TestCase):
    def test_una_vez_por_sesion(self):
        """La bienvenida, los avisos de versión y el fondo animado solo salían en Hyprland; y al reiniciar el escritorio no se repiten."""
        with tempfile.TemporaryDirectory() as d:
            f = (R / "lib/irokai/92-misc.sh").read_text(encoding="utf-8")
            fun = f[f.index("entrada_nueva() {"):f.index("primera_vez() {")]
            def entra():
                return subprocess.run(["bash", "-c", fun + "entrada_nueva"], env={"PATH": os.environ["PATH"], "XDG_RUNTIME_DIR": d, "WAYLAND_DISPLAY": "w"}).returncode
            self.assertEqual(entra(), 1)                                  # sin sesión gráfica, nada
            s = socket.socket(socket.AF_UNIX); s.bind(d + "/w")
            self.assertEqual((entra(), entra()), (0, 1))
            os.utime(d + "/w", (1, 1)); self.assertEqual(entra(), 0)      # otra sesión
            s.close()

    def test_el_escritorio_lo_llama(self):
        b = (R / "bin/irokai").read_text(encoding="utf-8")
        t = b[b.index("_noctalia|_escritorio)"):b.index("while :; do", b.index("_noctalia|_escritorio)"))]
        self.assertIn('[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && entrada_nueva; then ( exec "$IROKAI_HOME/bin/irokai" _arranque )', t)

    def test_la_bienvenida_no_tapa_otro_panel(self):
        f = (R / "lib/irokai/92-misc.sh").read_text(encoding="utf-8")
        self.assertLess(f.index('[ -z "$(qs_ipc panel estado)" ] && break'), f.index("shell_panel_open centro bienvenida"))

    def test_barra_de_sway(self):
        """En Debian la barra de sway se quedaba debajo de la de Irokai: aún arrancaba al llegarle el cambio."""
        import compositores
        linea = next(l for l in compositores.sway().splitlines() if l.startswith("exec_always"))
        self.assertGreaterEqual(linea.count("bar mode hide; swaymsg -q bar mode invisible"), 2)
        self.assertEqual((linea.count('"'), linea.endswith('"')), (2, True))      # entre comillas: sway corta por los «;»


if __name__ == "__main__":
    unittest.main()
