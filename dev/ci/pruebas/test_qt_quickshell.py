"""actualizar_seguro.py: un Qt nuevo sin Quickshell recompilado se retiene (Quickshell se cuelga con un Qt distinto)."""
import os, subprocess, sys, tempfile, unittest
from pathlib import Path

P = Path(__file__).resolve().parents[3] / "share" / "actualizar_seguro.py"


def corre(pendientes, con_qs=True):
    d = Path(tempfile.mkdtemp())
    (d / "p.txt").write_text(pendientes)
    (d / "c.conf").write_text("")
    env = dict(os.environ)
    if con_qs:
        (d / "qs").write_text("#!/bin/sh\n"); (d / "qs").chmod(0o755)
        env["PATH"] = f"{d}:{env['PATH']}"
    else:
        env["PATH"] = "/nonexistent"
    r = subprocess.run([sys.executable, str(P), str(d / "p.txt"), str(d / "c.conf")], capture_output=True, text=True, env=env)
    return r.stdout.splitlines()


class QtQuickshell(unittest.TestCase):
    def test_qt_sin_quickshell_se_retiene(self):
        o = corre("qt6-base 6.12.0-1 -> 6.12.1-1\nqt6-declarative 6.12.0-1 -> 6.12.1-1\nfirefox 1-1 -> 2-1\n")
        self.assertEqual(o[0].split(","), ["qt6-base", "qt6-declarative"])
        self.assertIn("Quickshell", o[1])

    def test_qt_con_quickshell_nuevo_pasa(self):
        o = corre("qt6-base 6.12.0-1 -> 6.12.1-1\nquickshell 0.3.2-1 -> 0.3.2-2\n")
        self.assertEqual(o[0], "")

    def test_solo_recompilacion_de_qt_pasa(self):
        o = corre("qt6-base 6.12.1-1 -> 6.12.1-2\n")
        self.assertEqual(o[0], "")

    def test_sin_quickshell_instalado_pasa(self):
        o = corre("qt6-base 6.12.0-1 -> 6.12.1-1\n", con_qs=False)
        self.assertEqual(o[0], "")


if __name__ == "__main__":
    unittest.main()
