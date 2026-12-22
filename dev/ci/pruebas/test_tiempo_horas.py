"""Tiempo: las horas que se ven empiezan en la actual aunque el pronóstico se bajara hace un rato (antes a las 15:10
salía «14:00» de primera), y cada hora guarda su instante real con el desfase horario de la ciudad."""
import re, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class Horas(unittest.TestCase):
    def test_servicio(self):
        t = (RAIZ / "shell/servicios/Tiempo.qml").read_text(encoding="utf-8")
        self.assertIn("x.ts > raiz.reloj - 3600000", t)
        # (desde el 08/12/2026 el instante real de cada hora lo pone share/tiempo.py: test_tiempo_met.py)
        self.assertIn('"ts": int(m.timestamp() * 1000)', (RAIZ / "share/tiempo.py").read_text(encoding="utf-8"))

    def test_vistas_usan_proximas(self):
        self.assertIn("Tiempo.proximas(24)", (RAIZ / "shell/componentes/CurvaHoras.qml").read_text(encoding="utf-8"))
        self.assertIn("Tiempo.proximas(1 + raiz.nHoras).slice(1)", (RAIZ / "shell/modulos/widgets/TiempoW.qml").read_text(encoding="utf-8"))
        for f in RAIZ.joinpath("shell").rglob("*.qml"):
            self.assertIsNone(re.search(r"model: \(?[^\n]*\? panel\.t\.horas|\.t\.horas\.slice|datos\.horas\.slice", f.read_text(encoding="utf-8")), f)


if __name__ == "__main__":
    unittest.main()
