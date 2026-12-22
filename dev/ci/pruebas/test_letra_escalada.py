"""Un panel encogido o un widget agrandado dibujaban la letra nativa escalada y perdía trazos: «Mín» se leía «M'n» (22/12/2026)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
L = lambda f: (R / f).read_text()


class LetraEscalada(unittest.TestCase):
    def test_quien_escala_lo_dice(self):
        self.assertIn("readonly property bool letraLibre: ventana.encaje < 1", L("componentes/Panel.qml"))
        self.assertIn("readonly property bool letraLibre: Math.abs(w.total - 1)", L("modulos/widgets/Widgets.qml"))

    def test_letra_e_iconos_escuchan(self):
        for f in ("componentes/Texto.qml", "componentes/Icono.qml"):
            t = L(f); self.assertIn("Estilo.escalado(", t, f); self.assertIn("escalador.letraLibre", t, f)
        # Material se queda en nativa: la de Qt le abre agujeros
        self.assertIn("!raiz.material && raiz.escalador", L("componentes/Icono.qml"))


class LetraGrande(unittest.TestCase):
    def test_no_se_pisan(self):
        m = L("modulos/sistema/Monitor.qml")
        self.assertIn("g.width - 58 - rotulo.implicitWidth", m)
        self.assertNotIn("height - 8)", m, "la gráfica tapaba su cifra")
        self.assertNotIn("height: 28", L("componentes/Calendario.qml"))


if __name__ == "__main__":
    unittest.main()
