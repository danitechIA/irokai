"""Tu foto (~/.face): sin foto, cada panel avisaba «Cannot open: file:///…/.face» porque la pedía a ciegas.
Todos la toman de Irokai.cara, que solo tiene valor si el archivo existe (recorrido anidado, 08/12/2026)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CaraSinAviso(unittest.TestCase):
    def test_nadie_pide_face_a_ciegas(self):
        malos = [str(p.relative_to(R)) for p in (R / "shell").rglob("*.qml")
                 if p.name != "Irokai.qml" and '"/.face"' in p.read_text(encoding="utf-8")]
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
