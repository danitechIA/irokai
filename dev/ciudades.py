"""Genera share/ciudades.tsv.gz: las ciudades para el tiempo, buscadas SIN internet (antes se buscaban en la API de
Open-Meteo y la automática salía de ip-api.com; las dos prohíben su versión gratis en productos de pago, auditoría 08/12/2026).

Datos: GeoNames cities5000 (https://download.geonames.org/export/dump/cities5000.zip), licencia CC BY 4.0
(aviso en share/AVISOS-TERCEROS.txt). Uso: python3 dev/ciudades.py <cities5000.txt>
Columnas: nombre · otros nombres (|) · país · lat · lon · habitantes · zona horaria.
Otros nombres solo de las de 50.000 habitantes o más y en letra latina (para que «Londres» o «Nueva York» se encuentren)."""
import gzip, re, sys
from pathlib import Path

LATINA = re.compile(r"^[A-Za-zÀ-ÖØ-öø-ÿĀ-žḀ-ỿ' .\-]{2,40}$")


def plano(s):
    import unicodedata
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn")


def main(origen):
    filas = []
    for l in open(origen, encoding="utf-8"):
        c = l.rstrip("\n").split("\t")
        nombre, alt, pais, lat, lon, hab, tz = c[1], c[3], c[8], c[4], c[5], int(c[14] or 0), c[17]
        otros = []
        if hab >= 50000:
            vistos = {plano(nombre)}
            for a in alt.split(","):
                a = a.strip()
                if LATINA.match(a) and plano(a) not in vistos:
                    vistos.add(plano(a)); otros.append(a)
        filas.append((nombre, "|".join(otros), pais, f"{float(lat):.4f}", f"{float(lon):.4f}", str(hab), tz))
    filas.sort(key=lambda f: -int(f[5]))
    destino = Path(__file__).resolve().parents[1] / "share/ciudades.tsv.gz"
    with gzip.open(destino, "wt", encoding="utf-8", compresslevel=9) as f:
        for x in filas:
            f.write("\t".join(x) + "\n")
    print(destino, len(filas), destino.stat().st_size)


if __name__ == "__main__":
    main(sys.argv[1])
