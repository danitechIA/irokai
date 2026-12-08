"""Panel de sesión: la última lista de opciones (forma «fila») no lleva icono Material ([4]). Al cambiar de forma o de
look, los Repeater de las otras formas se repintan un instante con ella y avisaban «Unable to assign [undefined] to
QString» (prueba de todos los looks en el Hyprland anidado, 08/12/2026)."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class SesionIconos(unittest.TestCase):
    def test_icono_material_con_valor_por_defecto(self):
        t = (R / "shell/modulos/sesion/Sesion_.qml").read_text(encoding="utf-8")
        usos = re.findall(r"text: (?:\w+\.)?modelData\[4\][^;]*;", t)
        self.assertTrue(usos)
        for u in usos:
            self.assertIn('|| ""', u)


if __name__ == "__main__":
    unittest.main()
