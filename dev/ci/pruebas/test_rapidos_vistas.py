"""Ajustes rápidos, vistas Wi-Fi y Bluetooth (04/12/2026, clics reales):
- el panel no encoge dentro de la vista: con la barra abajo, al apagar el Wi-Fi el interruptor saltaba ~370 px;
- la lista de Bluetooth no se llena de dispositivos sin nombre («68-FC-46-40-BD-99») al buscar."""
import re, unittest
from pathlib import Path

D = Path(__file__).resolve().parents[3] / "shell/modulos/rapidos"
R = (D / "Rapidos.qml").read_text(encoding="utf-8")
V = (D / "VistaConexion.qml").read_text(encoding="utf-8")


class RapidosVistas(unittest.TestCase):
    def test_no_encoge(self):
        self.assertIn("alto: Math.max(col.implicitHeight + 32, altoVista)", R)
        self.assertIn('panel.vista === "wifi" || panel.vista === "bluetooth") panel.altoVista = Math.max(', R)
        self.assertRegex(R, r"onAbriendo: \{[^}]*altoVista = 0")
        self.assertRegex(R, r"onVistaChanged: \{ altoVista = 0")

    def test_bluetooth_sin_direcciones(self):
        m = re.search(r"values: Bluetooth\.dispositivos\.filter\((.*)", V).group(1)
        self.assertIn("[-:]){5}", m)
        self.assertIn("d.paired || d.connected", m)

    def test_no_molestar_sin_mover_el_panel(self):
        # las opciones van en lugar de los dos botones (mismo alto): el panel no sube al pulsar la flecha
        self.assertIn("visible: !panel.dndOpciones", R)
        self.assertNotIn('visible: panel.vista === "inicio" && panel.dndOpciones', R)

    def test_las_filas_no_se_rehacen(self):
        """Cada búsqueda de redes o app que empezaba a sonar destruía todas las filas (también la que se estaba tocando)."""
        filas = re.findall(r"^            model: (.*)", V, re.M)
        self.assertEqual(len(filas), 6)
        for m in filas:
            self.assertTrue(m.startswith("ScriptModel {"), m)
        # por nombre: con objectProp, una fila que se mueve y cambia a la vez se quedaba con los datos viejos
        self.assertNotIn("objectProp", V)
        self.assertIn(".map(r => r.ssid)", V)


if __name__ == "__main__":
    unittest.main()
