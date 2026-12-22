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

    def test_enlace_de_la_videollamada(self):
        """El enlace para entrar: solo https y solo servicios conocidos (a tu calendario te puede invitar cualquiera)."""
        sys.path.insert(0, str(P.parent))
        import calendario as c
        for t, e in (("Entra en https://meet.google.com/abc-defg-hij.", "https://meet.google.com/abc-defg-hij"),
                     ("https://us02web.zoom.us/j/123?pwd=a", "https://us02web.zoom.us/j/123?pwd=a"),
                     ("<https://teams.microsoft.com/l/meetup-join/x>", "https://teams.microsoft.com/l/meetup-join/x"),
                     ("http://meet.google.com/abc", ""), ("https://meet.google.com.malo.es/x", ""), ("https://malo.es/zoom.us/j/1", ""),
                     ("https://malozoom.us/j/1", ""), ("file:///etc/passwd", ""), ("", "")):
            self.assertEqual(c.enlace_de(t), e, t)
        m = (datetime.now() + timedelta(days=2)).strftime("%Y%m%d")
        d, *_ = self.corre(ics(f"DTSTART:{m}T090000Z\r\nSUMMARY:A\r\nLOCATION:https://meet.jit.si/uno\r\n",
                               f"DTSTART:{m}T100000Z\r\nSUMMARY:B\r\nLOCATION:Sala 2\r\nDESCRIPTION:Hola\\nhttps://meet.jit.si/dos\\nadiós\r\n"))
        self.assertEqual([(e["lugar"], e["enlace"]) for e in d["eventos"]], [("", "https://meet.jit.si/uno"), ("Sala 2", "https://meet.jit.si/dos")])

    def test_el_aviso_se_ve_en_plena_ronda(self):
        """La cita avisa aunque estés en una ronda de enfoque, y dura más que un aviso corriente."""
        r = P.parent.parent / "shell/servicios"
        a = (r / "Agenda.qml").read_text(encoding="utf-8")
        self.assertIn('"string:x-irokai:cita", "-t", "30000"', a); self.assertIn("https:", a)
        self.assertIn('["ronda", "pospuesto", "cita"]', (r / "Notificaciones.qml").read_text(encoding="utf-8"))

    def test_utc_a_hora_local(self):
        m = (datetime.now() + timedelta(days=3)).strftime("%Y%m%d")
        d, *_ = self.corre(ics(f"DTSTART:{m}T090000Z\r\nDTEND:{m}T100000Z\r\nSUMMARY:Llamada\r\n"))
        self.assertIn(d["eventos"][0]["inicio"][11:16], ("10:00", "11:00"))   # Madrid: +1 en invierno, +2 en verano

    def test_zonas_de_outlook(self):
        """«Tokyo Standard Time», un nombre entre comillas con «:» y uno inventado con su VTIMEZONE caían a la hora local."""
        import json, os, subprocess, sys
        vt = ("BEGIN:VTIMEZONE\r\nTZID:Mi zona\r\nBEGIN:STANDARD\r\nDTSTART:16010101T000000\r\nTZOFFSETFROM:-0400\r\nTZOFFSETTO:-0500\r\nEND:STANDARD\r\n"
              "BEGIN:DAYLIGHT\r\nDTSTART:16010101T000000\r\nTZOFFSETFROM:-0500\r\nTZOFFSETTO:-0400\r\nEND:DAYLIGHT\r\nEND:VTIMEZONE\r\n"
              "BEGIN:VTIMEZONE\r\nTZID:(UTC+09:00) Rara\r\nBEGIN:STANDARD\r\nTZOFFSETTO:+0900\r\nEND:STANDARD\r\nEND:VTIMEZONE\r\n")
        evs = "".join(f"BEGIN:VEVENT\r\nSUMMARY:{n}\r\nDTSTART;TZID={z}:{d}\r\nEND:VEVENT\r\n" for n, z, d in (
            ("tokio", "Tokyo Standard Time", "20260115T180000"), ("madrid", "Romance Standard Time", "20260715T100000"),
            ("mia", "Mi zona", "20260115T040000"), ("comillas", '"(UTC+09:00) Rara"', "20260115T200000"),
            ("prefijo", "/mozilla.org/20050126_1/America/New_York", "20260115T050000"), ("nada", "No existe", "20260115T120000")))
        cod = ("import sys, json; sys.path.insert(0, sys.argv[1]); import calendario as c; from datetime import datetime as D\n"
               "print(json.dumps({e['titulo']: e['inicio'][11:16] for e in c.eventos_de(sys.stdin.read(), D(2026,1,1,tzinfo=c.LOCAL), D(2026,12,31,tzinfo=c.LOCAL))}))")
        r = subprocess.run([sys.executable, "-c", cod, str(Path(__file__).resolve().parents[3] / "share")], input="BEGIN:VCALENDAR\r\n" + vt + evs + "END:VCALENDAR\r\n",
                           capture_output=True, text=True, env={**os.environ, "TZ": "Europe/Madrid"})
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(json.loads(r.stdout), {"tokio": "10:00", "madrid": "10:00", "mia": "10:00", "comillas": "12:00", "prefijo": "11:00", "nada": "12:00"})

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


class RepeticionesReales(unittest.TestCase):
    """22/12/2026: el cambio de hora movía los eventos y se ignoraban repeticiones que usan Outlook y Apple."""
    CODIGO = """
import sys, json; sys.path.insert(0, sys.argv[1])
import calendario as c; from datetime import datetime
z = c.LOCAL; a, b = (datetime.fromisoformat(x).replace(tzinfo=z) for x in sys.argv[3:5])
t = "BEGIN:VCALENDAR\\nBEGIN:VEVENT\\nSUMMARY:x\\nDTSTART;TZID=Europe/Madrid:" + sys.argv[2] + "\\nEND:VEVENT\\nEND:VCALENDAR"
print(json.dumps([e["inicio"][5:16] for e in c.eventos_de(t, a, b)]))"""

    def dias(self, ev, a, b, tz="Europe/Madrid"):
        import json, os, subprocess, sys
        share = str(Path(__file__).resolve().parents[3] / "share")
        r = subprocess.run([sys.executable, "-c", self.CODIGO, share, ev, a, b], capture_output=True, text=True, env={**os.environ, "TZ": tz})
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_cambio_de_hora(self):
        s = "20260706T100000\nRRULE:FREQ=WEEKLY"
        self.assertEqual(self.dias(s, "2026-12-21", "2026-12-29"), ["12-21T10:00", "12-28T10:00"])
        self.assertEqual(self.dias(s, "2026-07-06", "2026-07-07"), ["07-06T10:00"])
        self.assertEqual(self.dias(s, "2026-12-21", "2026-12-22", "America/New_York"), ["12-21T04:00"])

    def test_laborables(self):
        self.assertEqual(self.dias("20261201T090000\nRRULE:FREQ=DAILY;BYDAY=MO,TU,WE,TH,FR", "2026-12-18", "2026-12-22"), ["12-18T09:00", "12-21T09:00"])
        self.assertEqual(self.dias("20260130T090000\nRRULE:FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=-1", "2026-10-01", "2026-12-01"), ["10-30T09:00", "11-30T09:00"])

    def test_dias_del_mes(self):
        self.assertEqual(self.dias("20261001T090000\nRRULE:FREQ=MONTHLY;BYMONTHDAY=1,15,-1", "2026-11-01", "2026-12-02"),
                         ["11-01T09:00", "11-15T09:00", "11-30T09:00", "12-01T09:00"])
        self.assertEqual(self.dias("20251127T090000\nRRULE:FREQ=YEARLY;BYMONTH=11;BYDAY=4TH", "2026-11-01", "2026-12-31"), ["11-26T09:00"])

    def test_hasta_un_dia_lo_incluye(self):
        self.assertEqual(self.dias("20261220T100000\nRRULE:FREQ=DAILY;UNTIL=20261221", "2026-12-20", "2026-12-31"), ["12-20T10:00", "12-21T10:00"])

    def test_diario_de_hace_anos(self):
        self.assertEqual(self.dias("20100101T080000\nRRULE:FREQ=DAILY", "2026-12-21", "2026-12-22"), ["12-21T08:00"])


if __name__ == "__main__":
    unittest.main()
