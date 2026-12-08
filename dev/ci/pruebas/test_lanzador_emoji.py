"""Modo emoji del lanzador («.» + palabras): banderas de países, palabras de chat y búsqueda por palabras sueltas."""
import json, re, unicodedata, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
DATOS = json.loads((RAIZ / "shell/datos/emoji.json").read_text(encoding="utf-8"))
QML = (RAIZ / "shell/modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")


def plano(s):
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn")


def buscar(q):   # lo mismo que hace Lanzador.qml: cada palabra tiene que estar, en cualquier orden
    ps = plano(q).split()
    return [e for e, n, k in DATOS if all(p in plano(n + " " + k) for p in ps)]


class LanzadorEmoji(unittest.TestCase):
    def test_busca_por_palabras_sueltas(self):
        # antes la frase entera tenía que aparecer tal cual: «gato risa» o «pulgar arriba» no encontraban nada
        self.assertRegex(QML, r"ps\.every\(x => e\.k\.indexOf\(x\) >= 0\)")
        self.assertIn("😹", buscar("gato risa"))
        self.assertIn("👍", buscar("pulgar arriba"))

    def test_banderas_y_palabras_de_chat(self):
        self.assertEqual(buscar("bandera españa"), ["🇪🇸"])
        self.assertIn("🇯🇵", buscar("bandera japon"))
        self.assertIn("😂", buscar("jaja"))
        self.assertIn("👍", buscar("like"))

    def test_sin_repetidos_ni_vacios(self):
        es = [e for e, _, _ in DATOS]
        self.assertEqual(len(es), len(set(es)))
        self.assertTrue(all(n.strip() for _, n, _ in DATOS))


if __name__ == "__main__":
    unittest.main()
