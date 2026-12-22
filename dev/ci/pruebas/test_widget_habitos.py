"""Widget «Hábitos»: la racha se cuenta por días del calendario y lo que haya en el archivo no lo rompe."""
import json, shutil, subprocess, unittest
from pathlib import Path

W = Path(__file__).resolve().parents[3] / "shell/modulos/widgets"


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Habitos(unittest.TestCase):
    def js(self, codigo, tz="Europe/Madrid"):
        f = (W / "Habitos.js").read_text().replace(".pragma library", "")
        r = subprocess.run(["node", "-e", f + ";console.log(JSON.stringify(" + codigo + "))"], capture_output=True, text=True, env={"PATH": "/usr/bin:/bin", "TZ": tz})
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_racha(self):
        self.assertEqual(self.js('[racha(["2026-12-22","2026-12-21","2026-12-20","2026-12-18"], "2026-12-22"), racha(["2026-12-21","2026-12-20"], "2026-12-22"),'
                                 'racha(["2026-12-20"], "2026-12-22"), racha([], "2026-12-22"), racha(["2027-01-01","2026-12-31"], "2027-01-01")]'), [3, 2, 0, 0, 2])

    def test_cambio_de_hora(self):
        # 25/10/2026 dura 25 h en Madrid y 29/03/2026, 23 h; en Santiago de Chile el cambio es a medianoche
        self.assertEqual(self.js('[ultimos("2026-10-27", 4), ultimos("2026-03-31", 4)]'),
                         [["2026-10-24", "2026-10-25", "2026-10-26", "2026-10-27"], ["2026-03-28", "2026-03-29", "2026-03-30", "2026-03-31"]])
        self.assertEqual(self.js('ultimos("2026-09-07", 3)', "America/Santiago"), ["2026-09-05", "2026-09-06", "2026-09-07"])

    def test_archivo_con_basura(self):
        self.assertEqual(self.js('[limpiar({}), limpiar([null, 3, { n: " " }, { n: "Leer", d: ["2026-12-22", "2026-12-22", 5, "ayer"] }, { n: "Andar" }])]'),
                         [[], [{"n": "Leer", "d": ["2026-12-22"]}, {"n": "Andar", "d": []}]])

    def test_marcar_y_desmarcar(self):
        self.assertEqual(self.js('[alternar([{ n: "a", d: [] }, { n: "b", d: [] }], 1, "2026-12-22"), alternar([{ n: "b", d: ["2026-12-22"] }], 0, "2026-12-22")]'),
                         [[{"n": "a", "d": []}, {"n": "b", "d": ["2026-12-22"]}], [{"n": "b", "d": []}]])

    def test_no_sale_en_el_bloqueo(self):
        self.assertIn('["notas", "tareas", "habitos"].indexOf(w.modelData.tipo) < 0', (W.parent / "bloqueo/Pantalla_.qml").read_text())


if __name__ == "__main__":
    unittest.main()
