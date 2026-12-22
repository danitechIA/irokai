"""Sin datos del tiempo (sin red, ciudad que no existe, equipo sin zona horaria) el widget y los paneles enseñaban «--» o una
tarjeta vacía, sin decir por qué. Ahora todos ponen SinTiempo: el motivo y el botón que lo arregla (22/12/2026)."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class SinTiempo(unittest.TestCase):
    def test_todos_lo_dicen(self):
        for f in ("widgets/TiempoW", "hoy/Clima", "hoy/Hoy", "hoy/HoyDash", "hoy/HoyLateral", "rapidos/RapidosIsla", "rapidos/RapidosLateral"):
            with self.subTest(f): self.assertIn("SinTiempo {", (S / f"modulos/{f}.qml").read_text(encoding="utf-8"))
        self.assertNotIn('"--"', (S / "modulos/widgets/TiempoW.qml").read_text(encoding="utf-8"))

    def test_el_boton_arregla(self):
        t = (S / "servicios/Tiempo.qml").read_text(encoding="utf-8")
        self.assertIn('Paneles.abrir("centro", "buscar:" + Idioma.t("Ciudad"))', t)
        self.assertIn("raiz.sinCiudad = codigo === 3", t)
        self.assertIn("Tiempo.arreglar()", (S / "componentes/SinTiempo.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
