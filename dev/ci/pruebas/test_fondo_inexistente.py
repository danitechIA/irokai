"""«fondo poner /no/existe.png» por IPC (auditoría de robustez, 05/12/2026): se aplicaba y se guardaba como el fondo de siempre
y el gancho lo apuntaba (escritorio sin fondo hasta elegir otro). Ahora el shell comprueba con test -f antes de ponerlo
(el último pedido manda) y el gancho del CLI ignora rutas que no existen."""
import os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class FondoInexistente(unittest.TestCase):
    def test_shell_comprueba(self):
        f = (R / "shell/servicios/Fondo.qml").read_text(encoding="utf-8")
        self.assertIn('existe.command = ["test", "-f", ruta]', f)
        self.assertIn("if (p[0] !== existe.command[2])", f)
        self.assertIn("if (codigo === 0) raiz._aplicar(p[0], p[1])", f)

    def test_gancho_ignora(self):
        with tempfile.TemporaryDirectory() as h:
            # entorno limpio: con los XDG_*_HOME de quien lo lanza leería (y escribiría) su estado real
            env = {"HOME": h, "IROKAI_PRUEBAS": "1", "IROKAI_HOME": str(R), "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8"}
            r = subprocess.run(["bash", str(R / "bin/irokai"), "_gancho-fondo", "/no/existe.png"], env=env,
                               capture_output=True, text=True, timeout=30)
            self.assertEqual(r.returncode, 0, r.stdout[-300:] + r.stderr[-300:])
            self.assertFalse((Path(h) / ".local/state/irokai/ultimo-gancho").exists())


    def test_pruebas_no_tocan_el_estado_real(self):
        """Con IROKAI_PRUEBAS=1, unas XDG_*_HOME fuera del HOME de la prueba se ignoran (escribían en el estado real)."""
        with tempfile.TemporaryDirectory() as h, tempfile.TemporaryDirectory() as real:
            env = {"HOME": h, "IROKAI_PRUEBAS": "1", "IROKAI_HOME": str(R), "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8",
                   "XDG_STATE_HOME": real, "XDG_CONFIG_HOME": real, "XDG_CACHE_HOME": real}
            subprocess.run(["bash", str(R / "bin/irokai"), "_gancho-fondo", "/no/existe.png"], env=env, capture_output=True, timeout=30)
            subprocess.run(["bash", str(R / "bin/irokai"), "fondo", "actual"], env=env, capture_output=True, timeout=30)
            self.assertEqual(os.listdir(real), [])


if __name__ == "__main__":
    unittest.main()
