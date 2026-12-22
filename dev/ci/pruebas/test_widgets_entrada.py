"""22/12/2026: los widgets entran con animación propia (Movimiento → Widgets) y solo los nuevos: guardar cualquier ajuste los
rehace todos y antes volvían a aparecer todos con un fundido."""
import json, subprocess, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"

class Entrada(unittest.TestCase):
    def setUp(self): self.w = (R / "modulos/widgets/Widgets.qml").read_text(encoding="utf-8")

    def test_solo_los_nuevos(self):
        self.assertIn("!ventana.vistos[ventana.clave(modelData)]", self.w)
        self.assertRegex(self.w, r"onMiosChanged: [^\n]*apuntar\.restart\(\)")

    def test_cada_opcion_hace_algo(self):
        e = (R / "nucleo/Esquema.js").read_text(encoding="utf-8")
        linea = next(l for l in e.split("\n") if 'k: "widgetsEntrada"' in l)
        for o in ("subir", "crecer", "borde", "girar", "fundido", "ninguna"):
            self.assertIn(f'["{o}"', linea); self.assertIn(f'"{o}"', self.w)

    def test_la_zona_de_clic_se_mide_al_acabar(self):
        """Se medía a mitad de la entrada: los primeros 30 px de cada widget (y el buscador entero) no recibían clics."""
        self.assertRegex(self.w, r"id: aparecer; onStopped: mascaraLuego\.restart\(\)")

    def test_los_escritorios_usan_valores_que_existen(self):
        t = (R / "nucleo/Ejemplos.js").read_text(encoding="utf-8")
        import re
        v = re.findall(r'widgetsEntrada: "(\w+)"', t)
        self.assertGreaterEqual(len(v), 10); self.assertLessEqual(set(v), {"subir", "crecer", "borde", "girar", "fundido", "ninguna"})
        self.assertRegex((R / "nucleo/Looks.js").read_text(encoding="utf-8"), r'(?s)const deLook = \[[^\]]*"widgetsEntrada"')

if __name__ == "__main__": unittest.main()
