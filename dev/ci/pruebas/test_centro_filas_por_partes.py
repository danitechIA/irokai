"""Centro: las filas que no se ven al abrir se construyen en los fotogramas siguientes (Loader asíncrono). La pestaña Barra
(70 filas) congelaba ~240 ms el hilo principal (04/12/2026, dev/rendimiento.py). La prueba por IPC trabaja con los datos,
no con las filas dibujadas, así que no depende de cuándo aparezcan."""
import unittest
from pathlib import Path

C = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")


class CentroFilasPorPartes(unittest.TestCase):
    def test(self):
        self.assertIn("asynchronous: !(sec.index === 0 && index < 8)", C)
        self.assertIn("const f = panel.filaPorId(id); if (!f) return \"no-existe\"", C)


if __name__ == "__main__":
    unittest.main()
