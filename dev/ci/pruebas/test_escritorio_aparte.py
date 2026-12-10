"""El escritorio relanzado desde una terminal (irokai-version, irokai volver, diagnóstico) vivía en el grupo de esa terminal:
el 05/12/2026 systemd-oomd mató la terminal y se llevó el escritorio entero (auditoría de robustez). Ahora se lanza con
«aparte» (systemd-run --user --scope; setsid si no hay systemd)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import os, re, shutil, subprocess, tempfile, time, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class EscritorioAparte(unittest.TestCase):
    def test_nadie_lanza_con_setsid_a_secas(self):
        for f in ("bin/irokai", "dev/cambiar-version.sh"):
            t = cli() if f == "bin/irokai" else (R / f).read_text(encoding="utf-8")
            self.assertIn("aparte() {", t, f)
            self.assertNotRegex(t, r'setsid "\$[A-Z_]+(/\.local)?/bin/irokai" _(noctalia|escritorio)', f)

    def test_sin_systemd_usa_setsid(self):
        with tempfile.TemporaryDirectory() as h:
            marca = Path(h) / "hecho"
            guion = re.search(r"^aparte\(\) \{.*?\n\s+else .*?fi; \}", cli(), re.M | re.S).group(0)
            env = {"PATH": "/usr/bin:/bin", "HOME": h}
            # sin gestor de usuario (sin DBUS ni XDG_RUNTIME_DIR): tiene que lanzarlo igual
            subprocess.run(["bash", "-c", guion + f'\naparte touch "{marca}"'], env=env, timeout=20)
            for _ in range(50):
                if marca.exists(): break
                time.sleep(0.1)
            self.assertTrue(marca.exists())


if __name__ == "__main__":
    unittest.main()
