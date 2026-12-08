"""probar-menus: la forma de un panel (rapidosCara, hoyCara…) se elige en shell.qml, no en modulos/; la prueba no
sabía qué panel abrir y daba «sin efecto» a las formas de los Ajustes rápidos (auditoría 07/12/2026)."""
import re, unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "dev/probar-menus.py").read_text()


class ProbarMenusFormas(unittest.TestCase):
    def test_panel_de_la_forma(self):
        pat = re.search(r're\.match\(r"(\^\(rapidos.*?\$)"', T).group(1)
        for k, p in (("rapidosCara", "rapidos"), ("hoyCara", "hoy"), ("musicaForma", "musica"), ("cambiadorModo", "cambiador")):
            self.assertEqual(re.match(pat, k).group(1), p)
