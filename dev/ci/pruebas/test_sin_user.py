"""Sin la variable USER (sesiones sin systemd, contenedores) la terminal de Irokai la averigua sola.

El informe de soporte quita el nombre de usuario buscándolo por $USER: vacío, se quedaba escrito."""
import os, pwd, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class SinUser(unittest.TestCase):
    def test_se_averigua(self):
        texto = (RAIZ / "bin/irokai").read_text(encoding="utf-8")
        linea = next(l for l in texto.splitlines() if l.startswith('[ -n "${USER:-}" ]'))
        ent = {"PATH": os.environ["PATH"]}
        r = subprocess.run(["bash", "-c", linea + '\nprintf %s "$USER"'], capture_output=True, text=True, env=ent, timeout=10)
        self.assertEqual(r.stdout, pwd.getpwuid(os.getuid()).pw_name)
        self.assertLess(texto.index(linea), texto.index('IROKAI_HOME="$(cd'))


if __name__ == "__main__":
    unittest.main()
