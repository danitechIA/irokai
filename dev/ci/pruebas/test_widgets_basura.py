"""Widgets con basura (auditoría de robustez, 05/12/2026): «ajuste poner widgets» guardaba null, números, tipos vacíos,
posiciones infinitas y cualquier cantidad (207). El esquema los limpia (la prueba de verdad está en shell/prueba-ajustes.qml,
dev/ci/ajustes.sh). Y la foto ~/.face solo se pide si existe (antes llenaba el registro de «Cannot open»)."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
leer = lambda f: (S / f).read_text(encoding="utf-8")


class WidgetsBasura(unittest.TestCase):
    def test_esquema_limpia(self):
        e = leer("nucleo/Esquema.js")
        self.assertIn('k: "widgets", tipo: "dato", def: [], limpiar:', e)
        self.assertIn(".slice(0, 40)", e)
        self.assertIn("return e.limpiar ? e.limpiar(l) : l", e)
        self.assertIn("widgets con basura se limpian", leer("prueba-ajustes.qml"))

    def test_cara_solo_si_existe(self):
        self.assertIn('property string cara: ""', leer("servicios/Irokai.qml"))
        for f in ("modulos/widgets/SaludoW.qml", "modulos/bloqueo/Pantalla_.qml"):
            self.assertNotIn('"/.face")', leer(f), f)
            self.assertIn("Irokai.cara", leer(f), f)


if __name__ == "__main__":
    unittest.main()
