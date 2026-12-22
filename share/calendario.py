#!/usr/bin/env python3
"""Irokai calendars: reads iCal calendars (Google Calendar's "secret iCal address", Outlook, Nextcloud… or a local .ics)
and writes the next few days of events to ~/.cache/irokai/eventos.json for the desktop (Today, Calendar widget, reminders).

  calendario.py [--dias N] [--salida file]     (calendars: the "calendarios" key in ~/.config/irokai/shell.json)

No dependencies: a small iCalendar parser (VEVENT with DTSTART/DTEND/SUMMARY/LOCATION, time zones by TZID,
all-day events and RRULE repeats with FREQ DAILY/WEEKLY/MONTHLY/YEARLY, INTERVAL, COUNT, UNTIL, BYDAY, BYMONTHDAY, BYMONTH, BYSETPOS and EXDATE).
If a calendar can't be downloaded, its events from last time are used (they don't vanish on a network blip).
"""
import calendar, hashlib, json, os, re, sys, urllib.request
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
try:
    from zoneinfo import ZoneInfo
except ImportError:  # pragma: no cover
    ZoneInfo = None

HOME = Path.home()
CACHE = HOME / ".cache" / "irokai"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tiempo import zona_sistema  # noqa: E402


def zona_local():
    """The system's time zone with its rules, not today's offset: with a fixed one, whatever fell on the other side of the
    clock change came out an hour off (a weekly 10:00 meeting created in summer showed at 9:00 all winter)."""
    try:
        return ZoneInfo(zona_sistema())
    except Exception:
        return datetime.now().astimezone().tzinfo


LOCAL = zona_local()
DIAS_SEMANA = {"MO": 0, "TU": 1, "WE": 2, "TH": 3, "FR": 4, "SA": 5, "SU": 6}


# Outlook and Exchange write Windows' zone names; the usual ones, to the tz database
WINDOWS = {
    "Dateline Standard Time": "Etc/GMT+12", "Hawaiian Standard Time": "Pacific/Honolulu", "Alaskan Standard Time": "America/Anchorage",
    "Pacific Standard Time": "America/Los_Angeles", "Pacific Standard Time (Mexico)": "America/Tijuana", "US Mountain Standard Time": "America/Phoenix",
    "Mountain Standard Time": "America/Denver", "Central Standard Time": "America/Chicago", "Central Standard Time (Mexico)": "America/Mexico_City",
    "Central America Standard Time": "America/Guatemala", "Eastern Standard Time": "America/New_York", "US Eastern Standard Time": "America/Indiana/Indianapolis",
    "SA Pacific Standard Time": "America/Bogota", "Venezuela Standard Time": "America/Caracas", "Atlantic Standard Time": "America/Halifax",
    "SA Western Standard Time": "America/La_Paz", "Pacific SA Standard Time": "America/Santiago", "Paraguay Standard Time": "America/Asuncion",
    "Newfoundland Standard Time": "America/St_Johns", "E. South America Standard Time": "America/Sao_Paulo", "Argentina Standard Time": "America/Argentina/Buenos_Aires",
    "Montevideo Standard Time": "America/Montevideo", "Azores Standard Time": "Atlantic/Azores", "UTC": "UTC", "GMT Standard Time": "Europe/London",
    "Greenwich Standard Time": "Atlantic/Reykjavik", "Morocco Standard Time": "Africa/Casablanca", "Romance Standard Time": "Europe/Paris",
    "W. Europe Standard Time": "Europe/Berlin", "Central Europe Standard Time": "Europe/Budapest", "Central European Standard Time": "Europe/Warsaw",
    "W. Central Africa Standard Time": "Africa/Lagos", "GTB Standard Time": "Europe/Bucharest", "FLE Standard Time": "Europe/Kiev",
    "E. Europe Standard Time": "Europe/Chisinau", "Egypt Standard Time": "Africa/Cairo", "South Africa Standard Time": "Africa/Johannesburg",
    "Israel Standard Time": "Asia/Jerusalem", "Turkey Standard Time": "Europe/Istanbul", "Russian Standard Time": "Europe/Moscow",
    "Arab Standard Time": "Asia/Riyadh", "Arabian Standard Time": "Asia/Dubai", "Iran Standard Time": "Asia/Tehran", "Pakistan Standard Time": "Asia/Karachi",
    "India Standard Time": "Asia/Kolkata", "Bangladesh Standard Time": "Asia/Dhaka", "SE Asia Standard Time": "Asia/Bangkok", "China Standard Time": "Asia/Shanghai",
    "Singapore Standard Time": "Asia/Singapore", "Taipei Standard Time": "Asia/Taipei", "W. Australia Standard Time": "Australia/Perth",
    "Tokyo Standard Time": "Asia/Tokyo", "Korea Standard Time": "Asia/Seoul", "Cen. Australia Standard Time": "Australia/Adelaide",
    "AUS Central Standard Time": "Australia/Darwin", "E. Australia Standard Time": "Australia/Brisbane", "AUS Eastern Standard Time": "Australia/Sydney",
    "New Zealand Standard Time": "Pacific/Auckland",
}
DEL_ARCHIVO = {}        # zones the calendar describes itself (VTIMEZONE) under a name nobody knows: name → zone


def zona(nombre):
    """TZID → its zone: a tz name, the long name Outlook writes, a tz name with a prefix ("/mozilla.org/…/Europe/Madrid"), or None"""
    nombre = nombre.strip('" ')
    for n in (nombre, WINDOWS.get(nombre), "/".join(nombre.split("/")[-2:]) if nombre.startswith("/") else None):
        try:
            if n:
                return ZoneInfo(n)
        except Exception:
            pass
    return DEL_ARCHIVO.get(nombre)


def zonas_del_archivo(lineas):
    """An invented name ("Customized Time Zone", "(UTC+01:00) Madrid…") comes with its offsets: the first known zone that has
    the same ones in winter and summer; if there's none, the standard offset, fixed."""
    def desfase(v):
        m = re.fullmatch(r"([+-])(\d\d)(\d\d)(\d\d)?", v.strip())
        return timedelta(hours=int(m[2]), minutes=int(m[3])) * (-1 if m[1] == "-" else 1) if m else None
    nombre, parte, d = None, "", {}
    for l in lineas:
        k, _, v = linea(l)
        if k == "BEGIN" and v == "VTIMEZONE":
            nombre, d = None, {}
        elif k == "BEGIN":
            parte = v
        elif k == "TZID":
            nombre = v.strip('" ')
        elif k == "TZOFFSETTO" and desfase(v) is not None:
            d[parte] = desfase(v)              # (several rules over the years: the last one)
        elif k == "END" and v == "VTIMEZONE" and nombre and "STANDARD" in d and ZoneInfo and not zona(nombre):
            fijo, verano, DEL_ARCHIVO[nombre] = d["STANDARD"], d.get("DAYLIGHT", d["STANDARD"]), timezone(d["STANDARD"])
            for z in [LOCAL] + [zona(x) for x in WINDOWS.values()]:
                if z and {datetime(2026, m, 15, tzinfo=z).utcoffset() for m in (1, 7)} == {fijo, verano}:
                    DEL_ARCHIVO[nombre] = z
                    break
        elif k == "BEGIN" and v == "VEVENT":
            return


def desplegar(texto):
    """Joins folded lines (RFC 5545: a line starting with a space continues the previous one)."""
    return re.sub(r"\r?\n[ \t]", "", texto).splitlines()


def valor_texto(v):
    return v.replace("\\n", "\n").replace("\\N", "\n").replace("\\,", ",").replace("\\;", ";").replace("\\\\", "\\").strip()


# The video call of an event: only https and only on these sites (a calendar can be someone else's, and anyone can invite you)
REUNION = re.compile(r"https://(?:(?:[\w-]+\.)*(?:zoom\.us|webex\.com|whereby\.com)|meet\.google\.com|teams\.microsoft\.com|teams\.live\.com|meet\.jit\.si)/[^\s<>\"'\\]+", re.I)


def enlace_de(*textos):
    for t in textos:
        m = REUNION.search(t or "")
        if m:
            return m[0].rstrip(").,;")[:1000]
    return ""


def fecha(valor, params):
    """→ (datetime in the event's own time zone: repeats keep ITS wall clock, is_all_day)"""
    valor = valor.strip()
    if params.get("VALUE") == "DATE" or re.fullmatch(r"\d{8}", valor):
        d = datetime.strptime(valor[:8], "%Y%m%d")
        return d.replace(tzinfo=LOCAL), True
    utc = valor.endswith("Z")
    d = datetime.strptime(valor.rstrip("Z")[:15], "%Y%m%dT%H%M%S")
    if utc:
        d = d.replace(tzinfo=timezone.utc)
    elif params.get("TZID") and ZoneInfo:
        d = d.replace(tzinfo=zona(params["TZID"]) or LOCAL)
    else:
        d = d.replace(tzinfo=LOCAL)
    return d, False


def linea(l):
    """DTSTART;TZID=Europe/Madrid:20261201T100000 → ("DTSTART", {"TZID": …}, "20261201T100000")"""
    # (a quoted value can have ":" inside: TZID="(UTC+01:00) Madrid")
    m = re.match(r'^([A-Za-z0-9-]+)((?:;(?:"[^"]*"|[^":])*)?):(.*)$', l)
    if not m:
        return None, {}, ""
    params = {}
    for p in filter(None, m.group(2).split(";")):
        if "=" in p:
            k, v = p.split("=", 1)
            params[k.upper()] = v
    return m.group(1).upper(), params, m.group(3)


def eventos_de(texto, desde, hasta):
    salida, evs, ev, dentro, nivel = [], [], {}, False, 0
    lineas = desplegar(texto)
    DEL_ARCHIVO.clear(); zonas_del_archivo(lineas)      # (each calendar's own: two files can use one name for different zones)
    for l in lineas:
        if l.startswith("BEGIN:VEVENT"):
            ev, dentro = {"exdate": []}, True
            continue
        if l.startswith("BEGIN:") and dentro:
            nivel += 1            # VALARM inside the event: ignored
            continue
        if l.startswith("END:") and dentro and nivel:
            nivel -= 1
            continue
        if l.startswith("END:VEVENT"):
            dentro = False
            evs.append(ev)
            continue
        if not dentro or nivel:
            continue
        k, params, v = linea(l)
        try:
            if k == "DTSTART":
                ev["inicio"], ev["todo_dia"] = fecha(v, params)
            elif k == "DTEND":
                ev["fin"], _ = fecha(v, params)
            elif k == "DURATION":
                m = re.match(r"P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?", v)
                if m:
                    w, d_, h, mi, s = (int(x or 0) for x in m.groups())
                    ev["duracion"] = timedelta(weeks=w, days=d_, hours=h, minutes=mi, seconds=s)
            elif k == "SUMMARY":
                ev["titulo"] = valor_texto(v)[:200]
            elif k == "LOCATION":
                ev["lugar"] = valor_texto(v)[:200]
            elif k in ("X-GOOGLE-CONFERENCE", "X-MICROSOFT-SKYPETEAMSMEETINGURL", "URL", "DESCRIPTION"):
                ev[k] = valor_texto(v)
            elif k == "RRULE":
                ev["rrule"] = dict(p.split("=", 1) for p in v.split(";") if "=" in p)
            elif k == "EXDATE":
                for x in v.split(","):
                    ev["exdate"].append(fecha(x, params)[0])
            elif k == "STATUS":
                ev["estado"] = v.upper()
            elif k == "UID":
                ev["uid"] = v
            elif k == "RECURRENCE-ID":
                ev["recid"] = fecha(v, params)[0]
        except ValueError:
            pass
    # A single occurrence that was moved or cancelled (RECURRENCE-ID, as Google Calendar does) comes separately with the
    # same UID: it's taken out of the series (otherwise it showed twice, at the old and new time, or despite being cancelled)
    movidas = {}
    for e in evs:
        if e.get("uid") and "recid" in e:
            movidas.setdefault(e["uid"], []).append(e["recid"])
    for e in evs:
        if "recid" not in e and e.get("uid") in movidas:
            e["exdate"] = e["exdate"] + movidas[e["uid"]]
        salida += expandir(e, desde, hasta)
    return salida


def dias_del_mes(anio, mes, r, ini):
    """The days of that month a monthly (or yearly) rule falls on."""
    ult = calendar.monthrange(anio, mes)[1]
    porcion = [re.fullmatch(r"([+-]?\d{1,2})?(MO|TU|WE|TH|FR|SA|SU)", x) for x in r.get("BYDAY", "").split(",")]
    porcion = [(int(m.group(1) or 0), DIAS_SEMANA[m.group(2)]) for m in porcion if m]
    delmes = [int(x) for x in r.get("BYMONTHDAY", "").split(",") if re.fullmatch(r"[+-]?\d{1,2}", x)]
    delmes = {x if x > 0 else ult + 1 + x for x in delmes}   # -1: the last one
    if porcion:
        dias = set()
        for o, dsem in porcion:   # "the first Monday", "the last Friday" (1MO, -1FR); no number: every one of them
            esos = [d for d in range(1, ult + 1) if date(anio, mes, d).weekday() == dsem]
            if not o:
                dias.update(esos)
            elif -len(esos) <= (o - 1 if o > 0 else o) < len(esos):
                dias.add(esos[o - 1 if o > 0 else o])
        if delmes:
            dias &= delmes
    else:
        dias = delmes or {ini.day}
    dias = sorted(d for d in dias if 1 <= d <= ult)   # the 31st in a 30-day month: doesn't exist
    pos = [int(x) for x in r.get("BYSETPOS", "").split(",") if re.fullmatch(r"[+-]?\d{1,3}", x)]
    if pos:   # "the last working day": MO..FR with BYSETPOS=-1 (Outlook)
        dias = sorted({dias[p - 1 if p > 0 else p] for p in pos if p and -len(dias) <= (p - 1 if p > 0 else p) < len(dias)})
    return dias


def candidatos(ini, r, k):
    """The starts of the k-th period of the rule (day, week, month or year), in order. None: a rule we don't know."""
    freq = r.get("FREQ", "")
    paso = int(r["INTERVAL"]) if r.get("INTERVAL", "").isdigit() and int(r["INTERVAL"]) else 1
    semana = [DIAS_SEMANA[d[-2:]] for d in r.get("BYDAY", "").split(",") if d[-2:] in DIAS_SEMANA]
    meses = [int(x) for x in r.get("BYMONTH", "").split(",") if x.isdigit() and 1 <= int(x) <= 12]
    if freq == "DAILY":
        c = ini + timedelta(days=k * paso)
        cands = [c] if not semana or c.weekday() in semana else []
    elif freq == "WEEKLY":
        base = ini + timedelta(weeks=k * paso)
        lunes = base - timedelta(days=base.weekday())
        cands = sorted(lunes + timedelta(days=d) for d in set(semana)) if semana else [base]
    elif freq == "MONTHLY":
        m = ini.month - 1 + k * paso
        anio, mes = ini.year + m // 12, m % 12 + 1
        cands = [ini.replace(year=anio, month=mes, day=d) for d in dias_del_mes(anio, mes, r, ini)]
    elif freq == "YEARLY":
        anio = ini.year + k * paso
        cands = [ini.replace(year=anio, month=mes, day=d) for mes in sorted(set(meses)) or [ini.month] for d in dias_del_mes(anio, mes, r, ini)]
    else:
        return None
    return [c for c in cands if c >= ini and (not meses or c.month in meses)]


def expandir(ev, desde, hasta):
    if "inicio" not in ev or ev.get("estado") == "CANCELLED":
        return []
    ini = ev["inicio"]
    dur = ev.get("duracion") or ((ev["fin"] - ini) if "fin" in ev else (timedelta(days=1) if ev.get("todo_dia") else timedelta(0)))
    r = ev.get("rrule")
    inicios = []
    if not r:
        inicios = [ini]
    else:
        cuenta = int(r["COUNT"]) if r.get("COUNT", "").isdigit() else None
        fin_r = None
        if r.get("UNTIL"):
            try:
                fin_r, solo_dia = fecha(r["UNTIL"], {})
                if solo_dia:   # just a date: that whole day counts
                    fin_r = fin_r.replace(hour=23, minute=59, second=59)
                if not r["UNTIL"].strip().endswith("Z"):   # without a zone it's on the event's own clock
                    fin_r = fin_r.replace(tzinfo=ini.tzinfo)
            except ValueError:
                pass
        n = 0
        for k in range(20000):   # (a daily one for 54 years; it ends as soon as it goes past "hasta")
            cands = candidatos(ini, r, k)
            if cands is None:
                inicios = [ini]
                break
            parar = False
            for c in cands:
                if (fin_r and c > fin_r) or (cuenta is not None and n >= cuenta) or c > hasta:
                    parar = True
                    break
                n += 1
                inicios.append(c)
            if parar:
                break
    enlace = enlace_de(*(ev.get(k) for k in ("X-GOOGLE-CONFERENCE", "X-MICROSOFT-SKYPETEAMSMEETINGURL", "lugar", "URL", "DESCRIPTION")))
    lugar = "" if re.fullmatch(r"https?://\S+", ev.get("lugar", "")) else ev.get("lugar", "")      # (a bare link isn't a place)
    exc = {e.replace(second=0, microsecond=0) for e in ev["exdate"]}
    out = []
    for c in inicios:
        if c.replace(second=0, microsecond=0) in exc:
            continue
        f = c + dur if ev.get("todo_dia") else (c.astimezone(timezone.utc) + dur).astimezone(LOCAL)
        c = c.astimezone(LOCAL)
        if f <= desde and not (ev.get("todo_dia") and c.date() >= desde.date()):
            continue
        if c > hasta:
            continue
        out.append({"titulo": ev.get("titulo", "(sin título)"), "lugar": lugar, "enlace": enlace, "todoDia": bool(ev.get("todo_dia")),
                    "inicio": c.isoformat(), "fin": f.isoformat(), "ts": int(c.timestamp())})
    return out


def leer_calendarios():
    try:
        d = json.loads((HOME / ".config" / "irokai" / "shell.json").read_text(encoding="utf-8"))
        return [c for c in d.get("calendarios", []) if isinstance(c, str) and c.strip()]
    except (OSError, ValueError):
        return []


def bajar(url):
    url = url.strip()
    if url.startswith("webcal://"):
        url = "https://" + url[len("webcal://"):]
    if url.startswith(("http://", "https://")):
        req = urllib.request.Request(url, headers={"User-Agent": "Irokai-calendario"})
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.read(20 * 1024 * 1024).decode("utf-8", "replace")
    return Path(os.path.expanduser(url)).read_text(encoding="utf-8", errors="replace")


def main():
    a = sys.argv[1:]
    dias = int(a[a.index("--dias") + 1]) if "--dias" in a else 31
    destino = Path(a[a.index("--salida") + 1]) if "--salida" in a else CACHE / "eventos.json"
    desde = datetime.now(LOCAL).replace(hour=0, minute=0, second=0, microsecond=0)
    hasta = desde + timedelta(days=dias)
    try:
        previo = json.loads(destino.read_text(encoding="utf-8")).get("porCalendario", {})
    except (OSError, ValueError):
        previo = {}
    por, errores = {}, []
    for i, url in enumerate(leer_calendarios()):
        clave = hashlib.sha1(url.encode()).hexdigest()[:10]   # (hash() changes on every run)
        try:
            evs = eventos_de(bajar(url), desde, hasta)
            for e in evs:
                e["cal"] = i
            por[clave] = evs
        except Exception as e:  # offline or broken link: last time's events
            por[clave] = previo.get(clave, [])
            errores.append(f"calendario {i + 1}: {type(e).__name__}")
    todos = sorted((e for evs in por.values() for e in evs), key=lambda e: (e["ts"], not e["todoDia"]))
    destino.parent.mkdir(parents=True, exist_ok=True)
    tmp = destino.with_suffix(".tmp")
    tmp.write_text(json.dumps({"actualizado": int(datetime.now().timestamp()), "eventos": todos, "porCalendario": por, "errores": errores},
                              ensure_ascii=False), encoding="utf-8")
    os.replace(tmp, destino)
    print(f"{len(todos)} eventos" + (f" · {'; '.join(errores)}" if errores else ""))


if __name__ == "__main__":
    main()
