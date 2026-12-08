"""Sin avisos al compartir pantalla: Hyprland manda «screencast>>1,…»/«screencast>>0,…» y Notificaciones se calla
mientras tanto (ajuste silencioAlCompartir, de serie encendido)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class Compartir(unittest.TestCase):
    def test_evento_y_silencio(self):
        n = (R / "servicios/Notificaciones.qml").read_text(encoding="utf-8")
        self.assertIn('if (e.name === "screencast") raiz.compartiendo = e.data.split(",")[0] === "1"', n)
        self.assertIn("(compartiendo && Ajustes.a.silencioAlCompartir)", n)
        self.assertIn("import Quickshell.Hyprland", n)

    def test_ajuste_en_el_esquema(self):
        e = (R / "nucleo/Esquema.js").read_text(encoding="utf-8")
        self.assertRegex(e, r'k: "silencioAlCompartir", p: "avisos".*tipo: "si", def: true, comp: false')


if __name__ == "__main__":
    unittest.main()
