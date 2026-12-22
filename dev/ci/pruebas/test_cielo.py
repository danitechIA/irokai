"""El arco del sol y la luna en «Hoy»: qué tramo toca, por dónde va y cuánto queda (Cielo.js)."""
import json, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


@unittest.skipUnless(shutil.which("node"), "hace falta node")
class Cielo(unittest.TestCase):
    def tramo(self, hora, sale="08:14", pone="17:25"):
        m = lambda t: int(t[:2]) * 60 + int(t[3:])
        js = (R / "shell/nucleo/Cielo.js").read_text().replace(".pragma library", "")
        r = subprocess.run(["node", "-e", js + f";console.log(JSON.stringify(tramo({m(hora)},{m(sale)},{m(pone)})))"], capture_output=True, text=True, check=True)
        return json.loads(r.stdout)

    def test_de_dia_y_de_noche(self):
        self.assertEqual(self.tramo("08:14"), {"dia": True, "avance": 0, "quedan": 551})
        self.assertEqual(self.tramo("17:25"), {"dia": False, "avance": 0, "quedan": 889})
        for hora, dia, quedan in (("02:46", False, 328), ("23:59", False, 495), ("00:00", False, 494), ("17:24", True, 1)):
            r = self.tramo(hora); self.assertEqual((r["dia"], r["quedan"]), (dia, quedan), hora)
        self.assertLess(self.tramo("23:59")["avance"], self.tramo("00:01")["avance"])   # no salta a medianoche

    def test_en_el_norte_sin_noche(self):
        self.assertTrue(0 <= self.tramo("12:00", "00:00", "00:00")["avance"] <= 1)


if __name__ == "__main__":
    unittest.main()
