"""Apagar, reiniciar y suspender en distros sin systemd (Void, Artix, Alpine): no hay systemctl y los botones no hacían nada (22/12/2026)."""
import json, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class ApagarSinSystemd(unittest.TestCase):
    def pedir(self, que, *programas):
        js = (RAIZ / "shell/nucleo/Energia.js").read_text(encoding="utf-8").replace(".pragma library", "")
        r = subprocess.run(["node", "-e", js + f"\nconsole.log(JSON.stringify(orden({json.dumps(que)})))"], capture_output=True, text=True, check=True)
        with tempfile.TemporaryDirectory() as d:
            for p in programas:
                f = Path(d, p); f.write_text(f'#!/bin/sh\necho {p} "$@"\n'); f.chmod(0o755)
            orden = json.loads(r.stdout); orden[0] = shutil.which("sh")
            return subprocess.run(orden, env={"PATH": d}, capture_output=True, text=True).stdout.strip()

    def test_con_y_sin_systemd(self):
        self.assertEqual(self.pedir("poweroff", "systemctl", "loginctl"), "systemctl poweroff")
        self.assertEqual(self.pedir("poweroff", "loginctl"), "loginctl poweroff")
        self.assertEqual(self.pedir("reboot --firmware-setup", "loginctl"), "loginctl reboot --firmware-setup")

    def test_nadie_llama_a_systemctl_por_su_cuenta(self):
        for f in (RAIZ / "shell").rglob("*.qml"):
            with self.subTest(f=f.name):
                self.assertNotRegex(f.read_text(encoding="utf-8"), r'systemctl"?,? *"?(suspend|poweroff|reboot|hibernate)')


class BateriaDelBloqueo(unittest.TestCase):
    def test_como_en_la_barra(self):
        t = (RAIZ / "shell/modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8")
        self.assertIn("text: Signos.bateria }", t); self.assertIn("Signos.bateriaBaja ?", t)


if __name__ == "__main__":
    unittest.main()
