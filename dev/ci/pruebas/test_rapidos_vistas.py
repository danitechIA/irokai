"""Ajustes rápidos, vistas Wi-Fi y Bluetooth (04/12/2026, clics reales):
- el panel no encoge dentro de la vista: con la barra abajo, al apagar el Wi-Fi el interruptor saltaba ~370 px;
- la lista de Bluetooth no se llena de dispositivos sin nombre («68-FC-46-40-BD-99») al buscar."""
import re, unittest
from pathlib import Path

R = (Path(__file__).resolve().parents[3] / "shell/modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")


class RapidosVistas(unittest.TestCase):
    def test_no_encoge(self):
        self.assertIn("alto: Math.max(col.implicitHeight + 32, altoVista)", R)
        self.assertIn('panel.vista === "wifi" || panel.vista === "bluetooth") panel.altoVista = Math.max(', R)
        self.assertRegex(R, r"onAbriendo: \{[^}]*altoVista = 0")
        self.assertRegex(R, r"onVistaChanged: \{ altoVista = 0")

    def test_bluetooth_sin_direcciones(self):
        m = re.search(r"model: Bluetooth\.dispositivos\.filter\((.*)", R).group(1)
        self.assertIn("[-:]){5}", m)
        self.assertIn("d.paired || d.connected", m)

    def test_no_molestar_sin_mover_el_panel(self):
        # las opciones van en lugar de los dos botones (mismo alto): el panel no sube al pulsar la flecha
        self.assertIn("visible: !panel.dndOpciones", R)
        self.assertNotIn('visible: panel.vista === "inicio" && panel.dndOpciones', R)


if __name__ == "__main__":
    unittest.main()
