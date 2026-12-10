"""Tiempo con MET Norway y ciudades sin internet (auditoría legal 08/12/2026): Open-Meteo e ip-api.com prohíben su
versión gratis en productos de pago. share/tiempo.py da los mismos «datos» que antes (Tiempo.qml y todas las caras)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import CLI_FILES  # noqa: E402
import datetime as dt, json, sys, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(R / "share"))
import tiempo  # noqa: E402


class TiempoMET(unittest.TestCase):
    def test_sin_servicios_prohibidos(self):
        for p in [R / "shell/servicios/Tiempo.qml", R / "share/tiempo.py", *CLI_FILES]:
            s = p.read_text(encoding="utf-8")
            for x in ("open-meteo.com", "ip-api.com"):
                self.assertNotIn(x, s, p)

    def test_buscar_sin_red(self):
        self.assertEqual(tiempo.buscar("londres")["ciudad"], "Londres")
        self.assertEqual(tiempo.buscar("Barcelona")["tz"], "Europe/Madrid")
        self.assertEqual(tiempo.buscar("Valencia, VE")["tz"], "America/Caracas")
        self.assertIsNone(tiempo.buscar("Xyzzyqwe"))

    def test_automatica_por_zona(self):
        import os
        os.environ["TZ"] = "Europe/Madrid"
        try:
            self.assertEqual(tiempo.automatica()["ciudad"], "Madrid")
        finally:
            del os.environ["TZ"]

    def test_misma_forma_que_antes(self):
        j = json.loads((R / "dev/ci/pruebas/datos/met-barcelona.json").read_text())
        ahora = dt.datetime.fromisoformat(j["properties"]["timeseries"][1]["time"].replace("Z", "+00:00"))
        d = tiempo.convertir(j, tiempo.buscar("Barcelona"), ahora)
        self.assertTrue(all(isinstance(d["actual"][k], (int, bool)) for k in ("temp", "sensacion", "humedad", "codigo", "viento", "dia")))
        self.assertGreater(len(d["horas"]), 20)
        self.assertGreaterEqual(len(d["dias"]), 3)
        for x in d["dias"]:
            self.assertLessEqual(x["min"], x["max"])
            self.assertRegex(x["sale"], r"^0[78]:\d\d$")     # diciembre en Barcelona: sale a las 8 y pico
            self.assertRegex(x["pone"], r"^17:\d\d$")
        self.assertTrue(all(0 <= h["lluvia"] <= 100 and h["hora"][2] == ":" for h in d["horas"]))
        # la primera hora es la actual o la anterior, en hora de Barcelona (UTC+1 en diciembre)
        local = ahora.astimezone(dt.timezone(dt.timedelta(hours=1)))
        self.assertIn(d["horas"][0]["hora"], (local.strftime("%H:00"), (local - dt.timedelta(hours=1)).strftime("%H:00")))

    def test_simbolos(self):
        self.assertEqual(tiempo.codigo("clearsky_night"), 0)
        self.assertEqual(tiempo.codigo("heavyrainshowersandthunder_day"), 95)
        self.assertEqual(tiempo.codigo("lightsnow"), 71)

    def test_cita_y_va_en_el_paquete(self):
        a = (R / "share/AVISOS-TERCEROS.txt").read_text()
        self.assertIn("MET Norway", a)
        self.assertIn("GeoNames", a)
        self.assertTrue((R / "share/ciudades.tsv.gz").stat().st_size < 3_000_000)


if __name__ == "__main__":
    unittest.main()
