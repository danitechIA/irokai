"""share/calendario.py: eventos sueltos, de día completo, zonas horarias, repeticiones (RRULE/EXDATE) y calendario caído."""
import json, os, subprocess, sys, tempfile, unittest
from datetime import datetime, timedelta
from pathlib import Path

P = Path(__file__).resolve().parents[3] / "share" / "calendario.py"


def ics(*eventos):
    return "BEGIN:VCALENDAR\r\nVERSION:2.0\r\n" + "".join("BEGIN:VEVENT\r\n" + e + "END:VEVENT\r\n" for e in eventos) + "END:VCALENDAR\r\n"


class Calendario(unittest.TestCase):
    def corre(self, *textos, calendarios=None):
        h = Path(tempfile.mkdtemp())
        (h / ".config" / "irokai").mkdir(parents=True)
        rutas = []
        for i, t in enumerate(textos):
            f = h / f"c{i}.ics"; f.write_text(t); rutas.append(str(f))
        (h / ".config" / "irokai" / "shell.json").write_text(json.dumps({"calendarios": calendarios if calendarios is not None else rutas}))
        env = dict(os.environ, HOME=str(h), TZ="Europe/Madrid")
        r = subprocess.run([sys.executable, str(P), "--dias", "40"], capture_output=True, text=True, env=env)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads((h / ".cache" / "irokai" / "eventos.json").read_text()), h, env

    def test_evento_suelto_y_dia_completo(self):
        m = (datetime.now() + timedelta(days=2)).strftime("%Y%m%d")
        d, *_ = self.corre(ics(f"DTSTART;TZID=Europe/Madrid:{m}T100000\r\nDTEND;TZID=Europe/Madrid:{m}T110000\r\nSUMMARY:Médico\\, revisión\r\nLOCATION:Calle 1\r\n",
                               f"DTSTART;VALUE=DATE:{m}\r\nSUMMARY:Cumple\r\n"))
        t = {e["titulo"]: e for e in d["eventos"]}
        self.assertIn("Médico, revisión", t)
        self.assertEqual(t["Médico, revisión"]["inicio"][11:16], "10:00")
        self.assertTrue(t["Cumple"]["todoDia"])
        self.assertLess(d["eventos"].index(t["Cumple"]), d["eventos"].index(t["Médico, revisión"]))   # el de día completo, antes

    def test_utc_a_hora_local(self):
        m = (datetime.now() + timedelta(days=3)).strftime("%Y%m%d")
        d, *_ = self.corre(ics(f"DTSTART:{m}T090000Z\r\nDTEND:{m}T100000Z\r\nSUMMARY:Llamada\r\n"))
        self.assertIn(d["eventos"][0]["inicio"][11:16], ("10:00", "11:00"))   # Madrid: +1 en invierno, +2 en verano

    def test_repeticion_semanal_con_excepcion(self):
        ini = datetime.now().replace(hour=18, minute=0, second=0, microsecond=0) - timedelta(days=7)
        exc = ini + timedelta(days=14)
        d, *_ = self.corre(ics(f"DTSTART:{ini:%Y%m%dT%H%M%S}\r\nDURATION:PT1H\r\nRRULE:FREQ=WEEKLY;COUNT=6\r\nEXDATE:{exc:%Y%m%dT%H%M%S}\r\nSUMMARY:Gimnasio\r\n"))
        fechas = [e["inicio"][:10] for e in d["eventos"] if e["titulo"] == "Gimnasio"]
        self.assertNotIn(exc.strftime("%Y-%m-%d"), fechas)
        self.assertTrue(2 <= len(fechas) <= 5)

    def test_repeticion_movida_o_cancelada_sola(self):
        """RECURRENCE-ID (Google Calendar): la movida sale una vez, a la hora nueva; la cancelada no sale."""
        ini = datetime.now().replace(hour=9, minute=0, second=0, microsecond=0) + timedelta(days=1)
        mov, can = ini + timedelta(days=7), ini + timedelta(days=14)
        nueva = mov + timedelta(hours=3)
        d, *_ = self.corre(ics(
            f"UID:reu-1\r\nDTSTART:{ini:%Y%m%dT%H%M%S}\r\nDURATION:PT1H\r\nRRULE:FREQ=WEEKLY;COUNT=4\r\nSUMMARY:Reunión\r\n",
            f"UID:reu-1\r\nRECURRENCE-ID:{mov:%Y%m%dT%H%M%S}\r\nDTSTART:{nueva:%Y%m%dT%H%M%S}\r\nDURATION:PT1H\r\nSUMMARY:Reunión\r\n",
            f"UID:reu-1\r\nRECURRENCE-ID:{can:%Y%m%dT%H%M%S}\r\nDTSTART:{can:%Y%m%dT%H%M%S}\r\nSTATUS:CANCELLED\r\nSUMMARY:Reunión\r\n"))
        inicios = sorted(e["inicio"][:16] for e in d["eventos"] if e["titulo"] == "Reunión")
        self.assertEqual(len(inicios), 3, inicios)
        self.assertIn(nueva.strftime("%Y-%m-%dT%H:%M"), inicios)
        self.assertNotIn(mov.strftime("%Y-%m-%dT%H:%M"), inicios)
        self.assertNotIn(can.strftime("%Y-%m-%dT%H:%M"), inicios)

    def test_mensual_primer_lunes_y_ultimo_viernes(self):
        import calendar
        hoy = datetime.now()
        def nth(anio, mes, dsem, o):
            dias = [d for d in range(1, calendar.monthrange(anio, mes)[1] + 1) if datetime(anio, mes, d).weekday() == dsem]
            return dias[o - 1 if o > 0 else o]
        a, m = (hoy.year, hoy.month + 1) if hoy.month < 12 else (hoy.year + 1, 1)
        l1 = datetime(a, m, nth(a, m, 0, 1), 10); vu = datetime(a, m, nth(a, m, 4, -1), 17)
        d, *_ = self.corre(ics(f"DTSTART:{l1:%Y%m%dT%H%M%S}\r\nDURATION:PT1H\r\nRRULE:FREQ=MONTHLY;BYDAY=1MO;COUNT=2\r\nSUMMARY:Lunes\r\n",
                               f"DTSTART:{vu:%Y%m%dT%H%M%S}\r\nDURATION:PT1H\r\nRRULE:FREQ=MONTHLY;BYDAY=-1FR;COUNT=2\r\nSUMMARY:Viernes\r\n"))
        for e in d["eventos"]:
            f = datetime.fromisoformat(e["inicio"][:19])
            if e["titulo"] == "Lunes": self.assertEqual((f.weekday(), f.day <= 7), (0, True), e["inicio"])
            if e["titulo"] == "Viernes": self.assertEqual((f.weekday(), f.day > calendar.monthrange(f.year, f.month)[1] - 7), (4, True), e["inicio"])
        self.assertTrue(any(e["titulo"] == "Lunes" for e in d["eventos"]))

    def test_cancelado_y_largas_lineas(self):
        m = (datetime.now() + timedelta(days=1)).strftime("%Y%m%d")
        d, *_ = self.corre(ics(f"DTSTART:{m}T100000\r\nSUMMARY:Cancelado\r\nSTATUS:CANCELLED\r\n",
                               f"DTSTART:{m}T120000\r\nSUMMARY:Un título muy\r\n  largo partido\r\n"))
        self.assertEqual([e["titulo"] for e in d["eventos"]], ["Un título muy largo partido"])

    def test_calendario_caido_mantiene_lo_anterior(self):
        m = (datetime.now() + timedelta(days=1)).strftime("%Y%m%d")
        d, h, env = self.corre(ics(f"DTSTART:{m}T100000\r\nSUMMARY:Reunión\r\n"))
        self.assertEqual(len(d["eventos"]), 1)
        (h / "c0.ics").unlink()                                   # el calendario «se cae»
        subprocess.run([sys.executable, str(P), "--dias", "40"], capture_output=True, text=True, env=env)
        d2 = json.loads((h / ".cache" / "irokai" / "eventos.json").read_text())
        self.assertEqual([e["titulo"] for e in d2["eventos"]], ["Reunión"])
        self.assertTrue(d2["errores"])

    def test_sin_calendarios(self):
        d, *_ = self.corre(calendarios=[])
        self.assertEqual(d["eventos"], [])


if __name__ == "__main__":
    unittest.main()
