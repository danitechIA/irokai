"""08/12/2026: los widgets no se veían hasta Super+Shift+E. Un archivo .widgets-ocultos (de la 2.x) se volvía a aplicar en
cada arranque y el interruptor del Centro no lo borraba. Ahora la única verdad es el ajuste «widgetsOcultos»."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class WidgetsOcultos(unittest.TestCase):
    def test_el_arranque_no_los_oculta_por_un_archivo(self):
        s = cli()
        arranque = next(l for l in s.splitlines() if l.lstrip().startswith("_arranque)"))
        self.assertNotIn("desktop-widgets-hide", arranque)

    def test_el_interruptor_mira_el_ajuste(self):
        s = cli()
        self.assertNotRegex(s, r'touch "\$STATE/\.widgets-ocultos"')
        self.assertIn("cmd_ajuste_shell ver widgetsOcultos", s)

    def test_presentar_no_guarda_ocultos(self):
        s = (R / "shell/servicios/Pantalla.qml").read_text()
        self.assertNotIn("widgetsOcultos =", s)
        self.assertIn("Pantalla.presentando", (R / "shell/modulos/widgets/Widgets.qml").read_text())


if __name__ == "__main__":
    unittest.main()
