"""La fila «Canal de actualizaciones» del Centro leía d.canal, que _centro-json no mandaba: salía siempre «Estable» aunque
estuvieras en beta (lo encontró dev/probar-centro-aislado.sh, 05/12/2026; auditoría de robustez)."""
import json, os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CentroCanal(unittest.TestCase):
    def test_json_lleva_el_canal(self):
        with tempfile.TemporaryDirectory() as h:
            stub = Path(h) / "stub"; stub.mkdir()
            for c in ("qs", "hyprctl", "notify-send", "systemctl"):
                (stub / c).write_text("#!/bin/sh\nexit 0\n"); (stub / c).chmod(0o755)
            env = {"HOME": h, "IROKAI_PRUEBAS": "1", "PATH": f"{stub}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb"}
            subprocess.run(["bash", str(R / "bin/irokai"), "canal", "beta"], env=env, capture_output=True, timeout=60, stdin=subprocess.DEVNULL)
            r = subprocess.run(["bash", str(R / "bin/irokai"), "_centro-json"], env=env, capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
            self.assertEqual(json.loads(r.stdout)["canal"], "beta")


if __name__ == "__main__":
    unittest.main()
