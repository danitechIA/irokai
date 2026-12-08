#!/usr/bin/env python3
"""Calendarios de Irokai: lee calendarios iCal (enlace «iCal secreto» de Google Calendar, Outlook, Nextcloud… o un .ics local)
y deja los eventos de los próximos días en ~/.cache/irokai/eventos.json para el escritorio (Hoy, widget Calendario, avisos).

  calendario.py [--dias N] [--salida archivo]     (los calendarios: clave «calendarios» de ~/.config/irokai/shell.json)

Sin dependencias: parser de iCalendar propio (VEVENT con DTSTART/DTEND/SUMMARY/LOCATION, zonas horarias por TZID,
eventos de día completo y repeticiones RRULE con FREQ DAILY/WEEKLY/MONTHLY/YEARLY, INTERVAL, COUNT, UNTIL, BYDAY y EXDATE).
Si un calendario no se puede bajar, se usan sus eventos de la última vez (no desaparecen por un corte de red).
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
LOCAL = datetime.now().astimezone().tzinfo
DIAS_SEMANA = {"MO": 0, "TU": 1, "WE": 2, "TH": 3, "FR": 4, "SA": 5, "SU": 6}


def desplegar(texto):
    """Une las líneas partidas (RFC 5545: una línea que empieza por espacio continúa la anterior)."""
    return re.sub(r"\r?\n[ \t]", "", texto).splitlines()


def valor_texto(v):
    return v.replace("\\n", "\n").replace("\\N", "\n").replace("\\,", ",").replace("\\;", ";").replace("\\\\", "\\").strip()


def fecha(valor, params):
    """→ (datetime con zona local, es_dia_completo)"""
    valor = valor.strip()
    if params.get("VALUE") == "DATE" or re.fullmatch(r"\d{8}", valor):
        d = datetime.strptime(valor[:8], "%Y%m%d")
        return d.replace(tzinfo=LOCAL), True
    utc = valor.endswith("Z")
    d = datetime.strptime(valor.rstrip("Z")[:15], "%Y%m%dT%H%M%S")
    if utc:
        d = d.replace(tzinfo=timezone.utc)
    elif params.get("TZID") and ZoneInfo:
        try:
            d = d.replace(tzinfo=ZoneInfo(params["TZID"].strip('"')))
        except Exception:
            d = d.replace(tzinfo=LOCAL)
    else:
        d = d.replace(tzinfo=LOCAL)
    return d.astimezone(LOCAL), False


def linea(l):
    """«DTSTART;TZID=Europe/Madrid:20261201T100000» → ("DTSTART", {"TZID": …}, "20261201T100000")"""
    m = re.match(r"^([A-Za-z0-9-]+)((?:;[^:]*)?):(.*)$", l)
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
    for l in desplegar(texto):
        if l.startswith("BEGIN:VEVENT"):
            ev, dentro = {"exdate": []}, True
            continue
        if l.startswith("BEGIN:") and dentro:
            nivel += 1            # VALARM dentro del evento: se ignora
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
    # Una repetición movida o cancelada sola (RECURRENCE-ID, como hace Google Calendar) va aparte con el mismo UID:
    # se quita de la serie (antes salía dos veces, a la hora vieja y a la nueva; o seguía saliendo aunque la cancelaras)
    movidas = {}
    for e in evs:
        if e.get("uid") and "recid" in e:
            movidas.setdefault(e["uid"], []).append(e["recid"])
    for e in evs:
        if "recid" not in e and e.get("uid") in movidas:
            e["exdate"] = e["exdate"] + movidas[e["uid"]]
        salida += expandir(e, desde, hasta)
    return salida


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
        freq, paso = r.get("FREQ", ""), max(1, int(r.get("INTERVAL", "1") or 1))
        cuenta = int(r["COUNT"]) if r.get("COUNT", "").isdigit() else None
        fin_r = None
        if r.get("UNTIL"):
            try:
                fin_r = fecha(r["UNTIL"], {})[0]
            except ValueError:
                pass
        byday = [DIAS_SEMANA[d[-2:]] for d in r.get("BYDAY", "").split(",") if d[-2:] in DIAS_SEMANA] if freq == "WEEKLY" else []
        n, k = 0, 0
        while k < 5000:
            if freq == "DAILY":
                cands = [ini + timedelta(days=k * paso)]
            elif freq == "WEEKLY":
                base = ini + timedelta(weeks=k * paso)
                lunes = base - timedelta(days=base.weekday())
                cands = sorted(lunes + timedelta(days=d) for d in byday) if byday else [base]
                cands = [c for c in cands if c >= ini]
            elif freq == "MONTHLY":
                m = ini.month - 1 + k * paso
                anio, mes = ini.year + m // 12, m % 12 + 1
                nth = [(int(x[:-2]), DIAS_SEMANA[x[-2:]]) for x in r.get("BYDAY", "").split(",")
                       if x[-2:] in DIAS_SEMANA and re.fullmatch(r"[+-]?[1-5]", x[:-2] or "")]
                if nth:
                    # «el primer lunes», «el último viernes» (BYDAY=1MO, -1FR): antes salía el mismo día del mes que el primero
                    ult = calendar.monthrange(anio, mes)[1]
                    cands = []
                    for o, dsem in nth:
                        dias = [dd for dd in range(1, ult + 1) if datetime(anio, mes, dd).weekday() == dsem]
                        if -len(dias) <= (o - 1 if o > 0 else o) < len(dias):
                            cands.append(ini.replace(year=anio, month=mes, day=dias[o - 1 if o > 0 else o]))
                    cands = sorted(c for c in cands if c >= ini)
                else:
                    try:
                        cands = [ini.replace(year=anio, month=mes)]
                    except ValueError:
                        cands = []   # 31 en un mes de 30: no hay
            elif freq == "YEARLY":
                try:
                    cands = [ini.replace(year=ini.year + k * paso)]
                except ValueError:
                    cands = []
            else:
                cands = [ini] if k == 0 else []
                if k > 0:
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
            k += 1
    exc = {e.replace(second=0, microsecond=0) for e in ev["exdate"]}
    out = []
    for c in inicios:
        if c.replace(second=0, microsecond=0) in exc:
            continue
        f = c + dur
        if f <= desde and not (ev.get("todo_dia") and c.date() >= desde.date()):
            continue
        if c > hasta:
            continue
        out.append({"titulo": ev.get("titulo", "(sin título)"), "lugar": ev.get("lugar", ""), "todoDia": bool(ev.get("todo_dia")),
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
        clave = hashlib.sha1(url.encode()).hexdigest()[:10]   # (hash() cambia en cada ejecución)
        try:
            evs = eventos_de(bajar(url), desde, hasta)
            for e in evs:
                e["cal"] = i
            por[clave] = evs
        except Exception as e:  # sin red o enlace roto: lo de la última vez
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
