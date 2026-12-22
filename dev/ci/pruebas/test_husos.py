"""La hora de otras ciudades sale de un solo sitio (servicios/Husos.qml), con su horario de verano: el widget Reloj sumaba horas fijas a UTC."""
import unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"
def l(f): return (R / f).read_text(encoding="utf-8")

class Husos(unittest.TestCase):
    def test_compartido(self):
        self.assertIn("singleton Husos 1.0 Husos.qml", l("servicios/qmldir"))
        for f in ("modulos/widgets/MundoW.qml", "modulos/widgets/RelojW.qml"):
            t = l(f); self.assertIn("Husos.leer(", t); self.assertIn("Husos.pedir(", t); self.assertNotIn("Process {", t)
    def test_reloj_usa_la_zona_y_si_no_la_fija(self):
        self.assertIn('d !== undefined ? d : Cat.opcion(datos, "zonaExtra") || 0', l("modulos/widgets/RelojW.qml"))
    def test_sin_restos_al_escribir(self):
        self.assertIn("zonas.filter(z => !miradas.includes(z) || desfases[z] !== undefined).concat(n)", l("servicios/Husos.qml"))

class ConVentanas(unittest.TestCase):
    def test_en_todos_los_compositores(self):
        t = (R.parent / "lib/irokai/40-looks.sh").read_text(encoding="utf-8")
        self.assertIn('escritorio_con_apps() { [ "$(qs_ipc sesion conVentanas 2>/dev/null)" = true ]; }', t)
        self.assertIn("function conVentanas(): bool { return raiz.hayVentanasALaVista() }", l("servicios/Sesion.qml"))

if __name__ == "__main__": unittest.main()
