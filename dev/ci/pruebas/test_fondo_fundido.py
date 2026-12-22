"""Fondo: el fundido entre imágenes con cambios muy seguidos (varios Super+N). Antes la nueva se cargaba en la capa que
estaba en pantalla (negro mientras cargaba) y al acabar se vaciaba la más nueva: fondo negro o el de antes. Ahora la
capa visible no se toca hasta que la nueva ha entrado, gana siempre la última pedida y una imagen rota no deja negro."""
import os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]


@unittest.skipUnless(shutil.which("qs") and shutil.which("magick"), "sin Quickshell o ImageMagick")
class FondoFundido(unittest.TestCase):
    def test_cambios_seguidos(self):
        with tempfile.TemporaryDirectory() as t:
            # accent, space and # in the path: loaded but never shown until 22/12/2026 (~/Imágenes, at the first login)
            t = os.path.join(t, "Imágenes de # hoy"); os.mkdir(t)
            for i, c in enumerate(("#c0392b", "#27ae60", "#2980b9"), 1):
                subprocess.run(["magick", "-size", "320x180", "xc:" + c, f"{t}/f{i}.png"], check=True)
            q = Path(t) / "prueba.qml"
            q.write_text((AQUI / "fondo_fundido.qml").read_text(encoding="utf-8").replace("DIR", t), encoding="utf-8")
            env = dict(os.environ, IROKAI_PRUEBAS="1", IROKAI_HOME=str(REPO), IROKAI_BIN=str(REPO / "bin/irokai"), OBJETIVO="p",
                       RENDER_ESPERA="5400", RENDER_VER="DEPURA|ERROR|caused")
            r = subprocess.run(["bash", str(REPO / "dev/render.sh"), f"{t}/x.png", str(q)], capture_output=True, text=True, env=env, timeout=80)
            salida = r.stdout + r.stderr
            self.assertNotIn("ERROR", salida, salida)
            self.assertRegex(salida, r"uno f2\.png", salida)                       # gana la última pedida
            m = re.search(r"final (\S+) malas (\d+) de (\d+)", salida)
            self.assertIsNotNone(m, salida)
            self.assertEqual(m.group(1), "f2.png", salida)                          # la rota no deja negro
            self.assertEqual(m.group(2), "0", salida)                               # nunca sin fondo visible
            self.assertGreater(int(m.group(3)), 100, salida)
            self.assertRegex(salida, r"base f3\.png", salida)                      # Super+N quickly: the base is the one coming in


if __name__ == "__main__":
    unittest.main()
