"""Panel Enfoque (Super+Mayús+O, 22/12/2026): registrado en todos los sitios, comparte ronda y lista con los widgets y calla los
avisos durante la ronda, menos los de la propia ronda."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
lee = lambda f: (R / f).read_text(encoding="utf-8")


class Enfoque(unittest.TestCase):
    def test_registrado(self):
        self.assertIn('Cargador { nombre: "enfoque"', lee("shell/shell.qml"))
        self.assertIn("panel alternar enfoque", lee("config/hypr/irokai-atajos.lua"))
        self.assertIn('"@enfoque"', lee("shell/modulos/lanzador/Acciones.js")); self.assertIn('"@enfoque"', lee("shell/modulos/lanzador/Lanzador.qml"))

    def test_hyprland_no_anima_ningun_panel(self):      # clima, musica y conexiones se animaban dos veces
        regla = re.search(r'name = "irokai-paneles".*?\^irokai-\(([^)]*)\)', lee("config/hypr/irokai.lua")).group(1).split("|")
        for p in ("clima", "musica", "conexiones", "enfoque", "hoy", "sistema"): self.assertIn(p, regla)

    def test_silencio(self):
        n = lee("shell/servicios/Notificaciones.qml")
        self.assertIn("silencioFirme || Pomodoros.callando", n); self.assertIn('"ronda"', n)
        self.assertIn("string:x-irokai:ronda", lee("shell/servicios/Pomodoros.qml"))

    def test_una_sola_lista_de_tareas(self):
        self.assertIn("ListaTareas {", lee("shell/modulos/widgets/TareasW.qml")); self.assertIn("ListaTareas {", lee("shell/modulos/enfoque/Enfoque.qml"))


if __name__ == "__main__":
    unittest.main()
