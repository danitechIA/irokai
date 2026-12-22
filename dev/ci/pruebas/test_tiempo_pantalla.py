"""Tiempo de pantalla: las cuentas (servicios/Uso.js) y el origen de la transición del fondo."""
import json, shutil, subprocess, unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Uso(unittest.TestCase):
    def js(self, expr, tz="Europe/Madrid"):
        src = (REPO / "shell/servicios/Uso.js").read_text(encoding="utf-8").replace(".pragma library", "")
        r = subprocess.run(["node", "-e", src + f"\nconsole.log(JSON.stringify({expr}))"], capture_output=True, text=True, env={"PATH": "/usr/bin:/bin:/usr/local/bin", "TZ": tz})
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_sumar(self):
        self.assertEqual(self.js('sumar(sumar({}, "2026-12-22", "kitty", 15), "2026-12-22", "kitty", 15)'), {"2026-12-22": {"kitty": 30}})
        self.assertEqual(self.js('sumar({}, "d", "constructor", 15)'), {"d": {"constructor": 15}})

    def test_semana_con_cambio_de_hora(self):
        # el 25/10/2026 tiene 25 horas y el 29/3 tiene 23: siete días distintos y seguidos
        for hoy, primero in (("2026, 9, 27, 0, 30", "2026-10-21"), ("2026, 2, 31, 23, 30", "2026-03-25")):
            s = self.js(f"semana({{}}, new Date({hoy})).map(d => d.clave)")
            self.assertEqual((s[0], len(set(s))), (primero, 7))

    def test_limpiar(self):
        d = {"2026-12-22": {"a": 60, "b": -3, "c": "x", "d": 1e9}, "2026-12-09": {"a": 1}, "2026-12-08": {"a": 1}, "2027-01-01": {"a": 1}, "raro": {"a": 1}, "2026-12-20": None}
        self.assertEqual(self.js(f'limpiar({json.dumps({"dias": d})}, new Date(2026, 11, 22))'), {"2026-12-22": {"a": 60}, "2026-12-09": {"a": 1}})
        for malo in ("null", "3", "[]", '{"dias": 4}'):
            self.assertEqual(self.js(f"limpiar({malo}, new Date())"), {})

    def test_texto(self):
        self.assertEqual(self.js("[20, 60, 3599, 3600, 5400].map(texto)"), ["< 1 min", "1 min", "59 min", "1 h", "1 h 30 min"])

    def test_no_guarda_titulos_y_viene_apagado(self):
        q = (REPO / "shell/servicios/Uso.qml").read_text(encoding="utf-8")
        self.assertNotIn(".title", q)
        e = (REPO / "shell/nucleo/Esquema.js").read_text(encoding="utf-8")
        self.assertRegex(e, r'k: "usoActivo".*def: false'); self.assertRegex(e, r'k: "descansoCada".*def: 0')


if __name__ == "__main__":
    unittest.main()
