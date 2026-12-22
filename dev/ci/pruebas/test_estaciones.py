"""22/12/2026: «Tinta» ponía el kanji de otoño encima de «22 diciembre». Lo que habla de una estación solo sale en la suya."""
import json, subprocess, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"


def js(e):
    c = (R / "nucleo/Estaciones.js").read_text(encoding="utf-8").replace(".pragma library", "")
    return json.loads(subprocess.run(["node", "-e", c + f";console.log(JSON.stringify({e}))"], capture_output=True, text=True, check=True).stdout)


class Estaciones(unittest.TestCase):
    def test_fechas_y_hemisferios(self):
        f = "[[2026,11,22],[2026,2,20],[2026,2,21],[2026,5,20],[2026,5,21],[2026,8,21],[2026,11,20],[2026,0,1]]"
        self.assertEqual(js(f + ".map(d => de(new Date(...d), 40))"), [3, 3, 0, 0, 1, 2, 2, 3])
        self.assertEqual(js("[de(new Date(2026,11,22), -34), de(new Date(2026,5,21), -34)]"), [1, 3])

    def test_en_invierno_no_sale_otra(self):
        l = '[["色"],["春"],["夏"],["秋の道"],["冬の音"],["花の雪"],["花"]]'
        self.assertEqual(js(f"[...new Set(Array.from({{length:60}}, (_, i) => delDia({l}, i, 3, porTitulo)[0]))].sort()"), sorted(["色", "冬の音", "花"]))

    def test_los_widgets_lo_usan(self):
        for w in ("KanjiW", "PoemaW"): self.assertIn("Estaciones.delDia(", (R / f"modulos/widgets/{w}.qml").read_text())


if __name__ == "__main__": unittest.main()
