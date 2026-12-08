"""Ajustes rápidos «lateral»: abrirlos colgaba el escritorio entero (08/12/2026, probar-paneles con ratón).
La rejilla de interruptores y la fila de botones redondos calculaban el ancho de sus hijos con su PROPIO ancho dentro
de un ColumnLayout con fillWidth: el implícito salía de los hijos y el layout volvía a cambiar el ancho → bucle sin fin
en el hilo principal (IPC sin respuesta, barra congelada). Se reprodujo y se comprobó el arreglo en el Hyprland anidado."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
F = R / "shell/modulos/rapidos/RapidosLateral.qml"


class LateralSinBucle(unittest.TestCase):
    def test_anchos_de_la_columna(self):
        t = F.read_text(encoding="utf-8")
        self.assertIn("id: columna", t)
        self.assertIn("readonly property real u: (columna.width - 6 * 5) / 6", t)
        self.assertIn("readonly property real w: (columna.width - 6 * 5) / 6", t)

    def test_nadie_mide_a_sus_hijos_con_su_propio_ancho_en_un_layout(self):
        # en todo el shell: un Grid/Row/Flow con Layout.fillWidth cuyo bloque reparte «(width - …)» entre sus hijos
        malos = []
        for p in (R / "shell").rglob("*.qml"):
            lineas = p.read_text(encoding="utf-8").splitlines()
            for i, l in enumerate(lineas):
                if re.match(r"\s*(Grid|Row|Flow)\s*\{", l):
                    bloque = "\n".join(lineas[i:i + 8])
                    if "Layout.fillWidth: true" in bloque and re.search(r"property (real|int) \w+: \(width\b", bloque):
                        malos.append(f"{p.relative_to(R)}:{i + 1}")
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
