"""El tiempo de Irokai (lo llama shell/servicios/Tiempo.qml; la CLI usa --buscar).

Antes: la ciudad y la previsión venían de Open-Meteo y la automática, de un servicio de IP. Las dos prohíben su
versión gratis en productos de pago (auditoría 08/12/2026). Ahora:
  - la ciudad se busca SIN internet en share/ciudades.tsv.gz (GeoNames, CC BY 4.0; la genera dev/ciudades.py);
  - la automática sale de la zona horaria del sistema (la ciudad más grande de esa zona), no de la IP;
  - la previsión es de MET Norway (api.met.no, CC BY 4.0, uso comercial permitido si se identifica la app y se les cita).
Salida (stdout): el JSON que guarda Tiempo.qml. Códigos de salida: 3 = no encuentro la ciudad · 7 = sin conexión.
Uso: python3 tiempo.py [--buscar CIUDAD]   (la ciudad para la previsión, en la variable CIUDAD; vacía = automática)"""
import datetime as dt, gzip, json, math, os, sys, unicodedata, urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

AQUI = Path(__file__).resolve().parent
UA = "Irokai/3 (escritorio para Linux) https://github.com/irokai"   # MET pide identificar la app
URL = "https://api.met.no/weatherapi/locationforecast/2.0/complete?lat={:.4f}&lon={:.4f}"


def plano(s):
    return " ".join("".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn").replace("-", " ").split())


def ciudades():
    with gzip.open(AQUI / "ciudades.tsv.gz", "rt", encoding="utf-8") as f:   # (ordenadas por habitantes)
        for l in f:
            n, otros, pais, lat, lon, hab, tz = l.rstrip("\n").split("\t")
            yield n, otros.split("|") if otros else [], pais, float(lat), float(lon), tz


def buscar(texto):
    """«Barcelona», «londres», «Valencia, VE»: la más poblada con ese nombre (o con ese país detrás de la coma)."""
    nombre, _, pais = texto.partition(",")
    q, pais = plano(nombre), plano(pais).upper()
    if not q:
        return None
    for n, otros, cc, lat, lon, tz in ciudades():
        if pais and cc != pais:
            continue
        if plano(n) == q:
            return {"ciudad": n, "lat": lat, "lon": lon, "tz": tz}
        for o in otros:
            if plano(o) == q:
                return {"ciudad": o, "lat": lat, "lon": lon, "tz": tz}
    return None


def zona_sistema():
    z = os.environ.get("TZ", "").lstrip(":")
    if not z:
        try:
            z = os.readlink("/etc/localtime").split("zoneinfo/", 1)[1]
        except (OSError, IndexError):
            z = ""
    return z


def automatica():
    z = zona_sistema()
    for n, otros, cc, lat, lon, tz in ciudades():
        if tz == z:
            return {"ciudad": n, "lat": lat, "lon": lon, "tz": tz}
    return None


# Símbolos de MET → códigos WMO (los que ya entienden Tiempo.qml y todas las caras)
WMO = {"clearsky": 0, "fair": 1, "partlycloudy": 2, "cloudy": 3, "fog": 45,
       "lightrain": 61, "rain": 63, "heavyrain": 65, "lightrainshowers": 80, "rainshowers": 81, "heavyrainshowers": 82,
       "lightsleet": 66, "sleet": 67, "heavysleet": 67, "lightsleetshowers": 66, "sleetshowers": 67, "heavysleetshowers": 67,
       "lightsnow": 71, "snow": 73, "heavysnow": 75, "lightsnowshowers": 85, "snowshowers": 85, "heavysnowshowers": 86}


def codigo(simbolo):
    s = (simbolo or "").split("_")[0]
    if "thunder" in s:
        return 96 if ("snow" in s or "sleet" in s) else 95
    return WMO.get(s, 3)


def lluvia(bloque):
    """Probabilidad de lluvia en %. MET solo la da en algunas zonas; si no, se estima con los litros previstos."""
    d = (bloque or {}).get("details", {})
    if "probability_of_precipitation" in d:
        return round(d["probability_of_precipitation"])
    mm = d.get("precipitation_amount", 0) or 0
    return 0 if mm <= 0 else 20 if mm < 0.2 else 50 if mm < 1 else 70 if mm < 3 else 90


def sol(fecha, lat, lon, zona):
    """Salida y puesta del sol (algoritmo de la NOAA, ±1-2 min), en hora local «HH:MM». Sin red ni otra API."""
    n = fecha.timetuple().tm_yday
    g = 2 * math.pi / 365 * (n - 1)
    eq = 229.18 * (0.000075 + 0.001868 * math.cos(g) - 0.032077 * math.sin(g) - 0.014615 * math.cos(2 * g) - 0.040849 * math.sin(2 * g))
    de = (0.006918 - 0.399912 * math.cos(g) + 0.070257 * math.sin(g) - 0.006758 * math.cos(2 * g) + 0.000907 * math.sin(2 * g)
          - 0.002697 * math.cos(3 * g) + 0.00148 * math.sin(3 * g))
    la = math.radians(lat)
    x = math.cos(math.radians(90.833)) / (math.cos(la) * math.cos(de)) - math.tan(la) * math.tan(de)
    if x > 1:
        return "", ""        # noche polar
    if x < -1:
        return "00:00", "23:59"   # sol de medianoche
    ha = math.degrees(math.acos(x))
    base = dt.datetime(fecha.year, fecha.month, fecha.day, tzinfo=dt.timezone.utc)
    a = lambda m: (base + dt.timedelta(minutes=m)).astimezone(zona).strftime("%H:%M")
    return a(720 - 4 * (lon + ha) - eq), a(720 - 4 * (lon - ha) - eq)


def prevision(lugar, ahora=None):
    req = urllib.request.Request(URL.format(lugar["lat"], lugar["lon"]), headers={"User-Agent": UA})
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            j = json.load(r)
    except (OSError, ValueError):
        sys.exit(7)
    return convertir(j, lugar, ahora)


def convertir(j, lugar, ahora=None):
    zona = ZoneInfo(lugar.get("tz") or "UTC")
    ahora = ahora or dt.datetime.now(dt.timezone.utc)
    serie = [(dt.datetime.fromisoformat(t["time"].replace("Z", "+00:00")), t["data"]) for t in j["properties"]["timeseries"]]
    hoy = ahora.astimezone(zona).date()
    soles = {}

    def es_dia(m):
        f = m.astimezone(zona)
        if f.date() not in soles:
            soles[f.date()] = sol(f.date(), lugar["lat"], lugar["lon"], zona)
        s, p = soles[f.date()]
        return bool(s) and s <= f.strftime("%H:%M") < p

    pasado = [x for x in serie if x[0] <= ahora]
    m0, d0 = pasado[-1] if pasado else serie[0]
    i0 = d0["instant"]["details"]
    sig = d0.get("next_1_hours") or d0.get("next_6_hours") or {}
    actual = {"temp": round(i0["air_temperature"]), "sensacion": round(i0.get("apparent_air_temperature", i0["air_temperature"])),
              "humedad": round(i0.get("relative_humidity", 0)), "codigo": codigo(sig.get("summary", {}).get("symbol_code")),
              "viento": round(i0.get("wind_speed", 0) * 3.6), "dia": es_dia(ahora)}

    horas = []
    for m, d in serie:
        if m < ahora - dt.timedelta(hours=1) or "next_1_hours" not in d or len(horas) >= 30:
            continue
        horas.append({"dia": es_dia(m), "hora": m.astimezone(zona).strftime("%H:%M"), "temp": round(d["instant"]["details"]["air_temperature"]),
                      "codigo": codigo(d["next_1_hours"]["summary"]["symbol_code"]), "lluvia": lluvia(d["next_1_hours"]),
                      "ts": int(m.timestamp() * 1000)})

    dias = []
    for k in range(7):
        f = hoy + dt.timedelta(days=k)
        del_dia = [(m, d) for m, d in serie if m.astimezone(zona).date() == f]
        if not del_dia:
            continue
        temps = [d["instant"]["details"]["air_temperature"] for _, d in del_dia]
        for _, d in del_dia:
            s6 = d.get("next_6_hours", {}).get("details", {})
            temps += [s6[c] for c in ("air_temperature_max", "air_temperature_min") if c in s6]
        # el cielo del día: el bloque de 6 h más cerca del mediodía
        con6 = [(abs(m.astimezone(zona).hour - 12), d["next_6_hours"]) for m, d in del_dia if "next_6_hours" in d]
        cielo = min(con6, key=lambda x: x[0])[1] if con6 else (del_dia[0][1].get("next_1_hours") or {})
        ll = [lluvia(d.get("next_1_hours") or d.get("next_6_hours")) for _, d in del_dia if d.get("next_1_hours") or d.get("next_6_hours")]
        s, p = sol(f, lugar["lat"], lugar["lon"], zona)
        dias.append({"fecha": f.isoformat(), "codigo": codigo(cielo.get("summary", {}).get("symbol_code")), "max": round(max(temps)),
                     "min": round(min(temps)), "lluvia": max(ll) if ll else 0, "sale": s, "pone": p})

    return {"ciudad": lugar["ciudad"], "lat": lugar["lat"], "lon": lugar["lon"], "hora": int(ahora.timestamp() * 1000),
            "fuente": "MET Norway", "actual": actual, "horas": horas, "dias": dias}


def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--buscar":
        r = buscar(sys.argv[2])
        if not r:
            sys.exit(3)
        print(r["ciudad"])
        return
    c = os.environ.get("CIUDAD", "").strip()
    lugar = buscar(c) if c else automatica()
    if not lugar:
        sys.exit(3)
    print(json.dumps(prevision(lugar), ensure_ascii=False))


if __name__ == "__main__":
    main()
