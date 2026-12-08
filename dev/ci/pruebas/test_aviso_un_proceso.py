"""Avisos con Irokai Shell: una pregunta (¿qué panel está abierto?) y el aviso, 2 procesos qs. Por el camino de Noctalia
eran 4 (status = vivo + panel + bloqueo, y mostrar): ~85 ms por aviso, dos en cada cambio de tema (04/12/2026)."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class AvisoUnProceso(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-aviso-")
        self.stubs = os.path.join(self.t, "stub"); os.makedirs(self.stubs)
        self.home = os.path.join(self.t, "home"); os.makedirs(self.home)
        self.log = os.path.join(self.t, "qs.log")
        for c in ("noctalia", "hyprctl", "pkill"):
            self.falso(c, "exit 0")
        self.notif = os.path.join(self.t, "notify.log")
        self.falso("notify-send", f'echo "$*" >> "{self.notif}"')

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def falso(self, nombre, cuerpo):
        p = os.path.join(self.stubs, nombre)
        open(p, "w").write(f"#!/bin/sh\n{cuerpo}\n"); os.chmod(p, 0o755)

    def aviso(self, panel_abierto="", shell=True):
        # qs falso: apunta cada llamada; «panel estado» responde el panel abierto (o falla si no hay shell)
        self.falso("qs", f'echo "$*" >> "{self.log}"\n' + ('case "$*" in *"panel estado"*) printf "%s" "' + panel_abierto + '" ;; esac; exit 0'
                                                       if shell else "exit 255"))
        env = {"HOME": self.home, "PATH": f"{self.stubs}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb", "XDG_RUNTIME_DIR": self.t}
        subprocess.run(["bash", str(R / "bin/irokai"), "_aviso", "Tema oscuro", "", "moon"], env=env, capture_output=True, timeout=30)
        return open(self.log).read().splitlines() if os.path.exists(self.log) else []

    def test_dos_procesos(self):
        l = [x for x in self.aviso() if "ipc call" in x]
        self.assertEqual(len(l), 2, l)
        self.assertIn("panel estado", l[0]); self.assertIn("aviso mostrar Tema oscuro  moon", l[1])

    def test_con_panel_abierto_no_sale(self):
        l = [x for x in self.aviso(panel_abierto="centro") if "ipc call" in x]
        self.assertEqual(len(l), 1, l)

    def test_sin_shell_sale_como_notificacion(self):
        l = [x for x in self.aviso(shell=False) if "ipc call" in x]
        self.assertTrue(l and "panel estado" in l[0])          # (luego, el camino de siempre: acaba en notify-send)
        self.assertIn("Tema oscuro", open(self.notif).read())


if __name__ == "__main__":
    unittest.main()
