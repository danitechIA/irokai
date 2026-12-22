"""Lo que está en marcha (grabación, temporizador, ronda) se ve en todas las formas de barra; y las órdenes existen desde el arranque."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class EnCurso(unittest.TestCase):
    def test_todas_las_barras(self):
        for f in (R / "modulos/barra").glob("Barra?*.qml"):
            if f.name == "BarraBase.qml": continue
            t = f.read_text(encoding="utf-8")
            self.assertRegex(t, r"Reloj\.fechaBarra\(|EnCurso\.corta", f.name)
            self.assertNotIn('visible: Ajustes.a.barraFecha !== ""', t, f.name)     # sin fecha elegida, la cuenta tampoco salía
        self.assertIn("if (EnCurso.tipo) return EnCurso.texto", (R / "servicios/Reloj.qml").read_text(encoding="utf-8"))

    def test_servicios_con_ordenes_desde_el_arranque(self):
        """«irokai … enfoque alternar» respondía «Target not found» hasta abrir su panel una vez."""
        s = (R / "shell.qml").read_text(encoding="utf-8")
        arranque = s[s.index("Component.onCompleted: {"):]; arranque = arranque[:arranque.index("]")]
        for f in list((R / "servicios").glob("*.qml")) + list((R / "nucleo").glob("*.qml")):
            t = f.read_text(encoding="utf-8")
            if "pragma Singleton" in t and "IpcHandler {" in t:
                self.assertTrue(re.search(rf"\b{f.stem}\b", arranque), f.stem)


if __name__ == "__main__":
    unittest.main()
