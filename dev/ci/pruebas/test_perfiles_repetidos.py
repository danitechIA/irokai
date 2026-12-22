"""Copias iguales de un escritorio: se reconocen por lo que ponen, y al limpiarlas se queda una de cada (la que esté en uso)."""
import shutil, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(R / "share"))
import perfil_escritorio as P  # noqa: E402


class Repetidos(unittest.TestCase):
    def setUp(self):
        self.t = Path(tempfile.mkdtemp(prefix="irokai-perfiles-")); self.addCleanup(shutil.rmtree, self.t, True)

    def perfil(self, n, contenido, **otros):
        (self.t / n).mkdir(); (self.t / n / "escritorio.json").write_text(contenido)
        for f, v in otros.items(): (self.t / n / f.replace("_", ".")).write_text(v)

    def test_se_queda_la_primera_de_cada(self):
        for n in ("cyber 10", "cyber 2", "cyber"): self.perfil(n, "a", ficha_json=n, vista_jpg=n)   # la foto y la ficha no cuentan
        self.perfil("otro", "b"); self.perfil("_h-1", "a")                                            # lo interno ni se mira
        self.assertEqual(P.repetidos(self.t), ["cyber 2", "cyber 10"])

    def test_no_quita_los_que_estan_en_uso(self):
        for n in ("a", "a 2", "a 3", "a 4"): self.perfil(n, "x")
        self.assertEqual(P.repetidos(self.t, ["a 2", "", "a 4"]), ["a", "a 3"])

    def test_version_nueva_de_la_tienda(self):
        self.perfil("nuevo", "v2"); self.perfil("mio", "v1")
        (self.t / "mio/origen").write_text("abc123 " + P.firma(self.t / "mio") + "\n")
        self.perfil("_llega", "v3")
        self.assertEqual(P.igual(self.t, self.t / "_llega", "abc123"), "mio")      # sin tocar: se actualiza
        self.assertEqual(P.igual(self.t, self.t / "_llega", "zzz999"), "")
        (self.t / "mio/escritorio.json").write_text("cambiado")
        self.assertEqual(P.igual(self.t, self.t / "_llega", "abc123"), "")         # tuyo: no se pisa

    def test_sin_carpeta(self):
        self.assertEqual((P.repetidos(self.t / "nada"), P.igual(self.t / "nada", self.t)), ([], ""))


if __name__ == "__main__":
    unittest.main()
