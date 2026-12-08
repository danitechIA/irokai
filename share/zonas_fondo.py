#!/usr/bin/env python3
"""Zonas tranquilas de un fondo, para colocar los widgets donde no tapan lo bonito (comparativa de escritorios).

Uso: zonas_fondo.py <imagen o vídeo>  → JSON {"ancho": 32, "alto": 18, "ruido": [576 valores 0..100]} por la salida.
El «ruido» de cada celda es cuánto detalle hay (contraste local + bordes): 0 = cielo liso, 100 = flores y ramas.
Lee un fotograma con ffmpeg (sirve para fotos, webp y fondos animados) a 320×180 en grises; sin Pillow ni numpy.
Guarda el resultado en ~/.cache/irokai/zonas/<nombre>-<tamaño>-<fecha>.json para no repetirlo.
"""
import json, os, subprocess, sys

AN, AL = 320, 180          # imagen de trabajo
CA, CL = 32, 18            # rejilla de celdas (10×10 px cada una)


def gris(ruta):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-frames:v", "1", "-vf", f"scale={AN}:{AL},format=gray",
                        "-f", "rawvideo", "-"], capture_output=True, timeout=30)
    if r.returncode or len(r.stdout) < AN * AL:
        raise SystemExit("no se pudo leer la imagen")
    return r.stdout[:AN * AL]


def ruido(px):
    celdas = []
    lado = AN // CA
    for cy in range(CL):
        for cx in range(CA):
            s = s2 = bordes = n = 0
            for y in range(cy * lado, cy * lado + lado):
                fila = y * AN
                for x in range(cx * lado, cx * lado + lado):
                    v = px[fila + x]; s += v; s2 += v * v; n += 1
                    if x + 1 < AN: bordes += abs(v - px[fila + x + 1])
                    if y + 1 < AL: bordes += abs(v - px[fila + AN + x])
            media = s / n
            desv = max(0.0, s2 / n - media * media) ** 0.5
            celdas.append(desv * 0.6 + bordes / n * 2.0)
    tope = max(celdas) or 1
    return [round(min(100, c / tope * 100)) for c in celdas]


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    ruta = sys.argv[1]
    st = os.stat(ruta)
    cache = os.path.expanduser("~/.cache/irokai/zonas")
    os.makedirs(cache, exist_ok=True)
    clave = os.path.join(cache, f"{os.path.basename(ruta)}-{st.st_size}-{int(st.st_mtime)}.json")
    if os.path.exists(clave):
        print(open(clave).read()); return
    d = {"ancho": CA, "alto": CL, "ruido": ruido(gris(ruta))}
    tmp = clave + ".tmp"
    with open(tmp, "w") as f: json.dump(d, f)
    os.replace(tmp, clave)
    print(json.dumps(d))


if __name__ == "__main__":
    main()
