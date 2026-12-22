"""Ratón y teclado desde Irokai también en sway y niri, sin perder lo del usuario (22/12/2026)."""
import json, os, re, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class Entrada(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.cfg = Path(t.name)

    def orden(self, guion, *a, **e):
        r = subprocess.run([sys.executable, str(RAIZ / "share" / guion), *a], capture_output=True, text=True, timeout=20,
                           env={**os.environ, "XDG_CONFIG_HOME": str(self.cfg), "IROKAI_DE_SERIE": "/no-existe", **e})
        self.assertEqual(r.returncode, 0, r.stderr); return r.stdout

    def test_sway(self):
        o = self.orden("entrada.py", "ordenes", "RATON_VELOCIDAD=-0.5", "RATON_NATURAL=si", "TECLADO=es,us", "RATON_TOQUE=")
        self.assertIn("input type:touchpad natural_scroll enabled", o); self.assertIn("input type:pointer pointer_accel -0.5", o)
        self.assertIn("xkb_options grp:alt_shift_toggle", o); self.assertNotIn(" tap ", o)

    def test_nada_raro_en_la_configuracion(self):
        self.assertEqual(self.orden("entrada.py", "ordenes", "TECLADO=es; exec rm", "RATON_VELOCIDAD=1\nexec x", "OTRA=1").strip(), "")

    def test_niri_conserva_lo_suyo(self):
        p = self.cfg / "niri/config.kdl"; p.parent.mkdir()
        p.write_text('input {\n    touchpad {\n        // off\n        tap\n        natural-scroll\n        scroll-factor 0.8\n    }\n}\nbinds { }\n')
        self.orden("compositores.py", "preparar", "niri")
        e = self.cfg / "niri/irokai-entrada.kdl"; self.assertTrue(e.exists())          # sin él, niri rechaza la configuración entera
        self.assertIn('include "irokai-entrada.kdl"', (self.cfg / "niri/irokai.kdl").read_text())
        self.orden("entrada.py", "poner", "niri", "RATON_NATURAL=no", "RATON_VELOCIDAD=0.4", "TECLADO=es")
        t = e.read_text(); tp = re.search(r"touchpad \{(.*?)\}", t, re.S)[1]
        self.assertIn("scroll-factor 0.8", tp); self.assertRegex(tp, r"(?m)^\s+tap$"); self.assertNotIn("natural-scroll", tp); self.assertIn("accel-speed 0.4", tp)
        self.assertIn('layout "es"', t)
        if shutil.which("niri"):
            r = subprocess.run(["niri", "validate", "-c", str(p)], capture_output=True, text=True, timeout=20); self.assertEqual(r.returncode, 0, r.stderr)
        self.orden("entrada.py", "poner", "niri"); self.assertNotIn("input", e.read_text())
        self.orden("compositores.py", "quitar", "niri"); self.assertFalse(e.exists())

    def test_estado_para_el_centro(self):
        f = self.cfg / "dev"; f.write_text('N: Name="ACME Touchpad"\n')
        o = self.orden("entrada.py", "estado", "RATON_VELOCIDAD=0.8", "RATON_ACELERACION=no", "TECLADO=es,us", IROKAI_ENTRADAS=str(f))
        r = subprocess.run([sys.executable, str(RAIZ / "share/compositor_datos.py")], input=o, capture_output=True, text=True).stdout.splitlines()
        self.assertEqual(r[2:], ["es,us", "0.800000", "no", "no", "no", "si"])


if __name__ == "__main__":
    unittest.main()
