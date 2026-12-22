"""La ventana de la contraseña de administrador: en la pantalla en la que estás, con todas oscurecidas (22/12/2026)."""
import unittest
from pathlib import Path

D = Path(__file__).resolve().parents[3] / "shell/modulos/polkit"
P, T = ((D / f).read_text(encoding="utf-8") for f in ("Polkit.qml", "PolkitTarjeta.qml"))


class Polkit(unittest.TestCase):
    def test_en_todas_las_pantallas_y_el_teclado_solo_en_una(self):
        self.assertIn("model: raiz.pide ? Quickshell.screens : []", P)
        self.assertIn("mia ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None", P)
        self.assertIn("active: ventana.mia", P)

    def test_no_salta_de_pantalla_mientras_escribes(self):
        """Se elige al abrir; solo cambia si esa pantalla se desconecta."""
        self.assertIn("if (p.indexOf(donde) < 0 || !pide) donde =", P)
        self.assertNotIn("Escena.focusedMonitor", P.split("Variants {")[1])

    def test_la_contrasena_no_se_queda(self):
        self.assertIn('flujo.submit(clave.text); clave.text = ""', T)
        self.assertIn("TextInput.Password", T)

    def test_tras_fallar_se_puede_escribir_otra_vez(self):
        self.assertIn("onEnabledChanged: if (enabled) { forceActiveFocus(); if (raiz.fallo) sacudir.restart() }", T)


if __name__ == "__main__":
    unittest.main()
