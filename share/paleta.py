#!/usr/bin/env python3
"""Saca una paleta de acento de una imagen (o vídeo ya convertido a fotograma).

Uso: paleta.py <imagen>
Imprime variables de shell: ACENTO, ACENTO2 y COLORES_IMAGEN="clave=#hex …",
que «irokai» mezcla con la estética de la carpeta para que cada fondo tenga su propio look.
"""
import colorsys
import re
import subprocess
import sys


def colores(img):
    out = subprocess.run(
        ["magick", img + "[0]", "-resize", "180x180", "+dither", "-colors", "12", "-format", "%c", "histogram:info:-"],
        capture_output=True, text=True, timeout=30).stdout
    res = []
    for linea in out.splitlines():
        m = re.search(r"(\d+):.*#([0-9A-Fa-f]{6})", linea)
        if m:
            n, h = int(m.group(1)), m.group(2)
            r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
            res.append((n, (r, g, b)))
    return res


def hexa(rgb):
    return "#" + "".join(f"{round(max(0, min(1, c)) * 255):02X}" for c in rgb)


def ajustar(rgb, v_min=0.72, s_max=0.85):
    """Lo hace legible sobre fondo oscuro: suficientemente claro y no chillón."""
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    return colorsys.hsv_to_rgb(h, min(s, s_max), max(v, v_min))


def distancia_tono(a, b):
    d = abs(a - b)
    return min(d, 1 - d)


def estetica_auto(cs, total):
    """Elige la estética base que mejor encaja con la imagen (tono, saturación y luz medias)."""
    luz = sum(n * colorsys.rgb_to_hsv(*c)[2] for n, c in cs) / total
    sat = sum(n * colorsys.rgb_to_hsv(*c)[1] for n, c in cs) / total
    # tono dominante ponderado por saturación (los grises no votan)
    votos = {}
    for n, c in cs:
        h, s_, v = colorsys.rgb_to_hsv(*c)
        if s_ > .2 and v > .2:
            votos[round(h * 12) % 12] = votos.get(round(h * 12) % 12, 0) + n * s_
    if sat < .08 or not votos:
        return "manga" if luz > .55 else "samurai"
    sector = max(votos, key=votos.get) * 30          # 0..330 grados
    if sector in (0, 330):  return "sakura" if luz > .7 else ("shonen" if luz < .35 else "samurai")
    if sector == 30:        return "anime" if sat > .3 else "calma"
    if sector == 60:        return "pixel" if sat > .5 else "calma"
    if sector in (90, 120, 150): return "montana" if luz < .5 else "calma"
    if sector == 180:       return "cachyos"
    if sector in (210, 240): return "retro" if sat > .5 and luz < .4 else ("anime" if luz > .45 else "lofi")
    if sector in (270, 300): return "retro" if sat > .4 else "lofi"
    return "anime"


def main():
    cs = colores(sys.argv[1])
    if not cs:
        return
    total = sum(n for n, _ in cs)
    print(f'ESTETICA_AUTO="{estetica_auto(cs, total)}"')
    puntuados = []
    for n, rgb in cs:
        h, s, v = colorsys.rgb_to_hsv(*rgb)
        if v < 0.22 or s < 0.22:
            continue
        puntuados.append((s * (v ** 0.6) * ((n / total) ** 0.35), h, rgb))
    puntuados.sort(reverse=True)
    if not puntuados:          # imagen en blanco y negro: que mande la estética de la carpeta
        print("MONOCROMO=si")
        return
    _, h1, a1 = puntuados[0]
    segundo = next((p for p in puntuados[1:] if distancia_tono(p[1], h1) > 0.08), None)
    if segundo:
        a2 = segundo[2]
    else:                      # una sola familia de color: usamos su complementario suave
        a2 = colorsys.hsv_to_rgb((h1 + 0.5) % 1, 0.45, 0.85)
    tercero = next((p for p in puntuados[1:] if distancia_tono(p[1], h1) > 0.08 and p is not segundo), None)
    a3 = tercero[2] if tercero else colorsys.hsv_to_rgb((h1 + 0.33) % 1, 0.4, 0.85)

    acento, acento2, acento3 = ajustar(a1, 0.62, 0.9), ajustar(a2), ajustar(a3)
    claro = colorsys.hsv_to_rgb(h1, 0.10, 0.93)
    print(f'ACENTO_IMG="{hexa(acento)[1:]}"')
    print(f'ACENTO2="{hexa(acento2)[1:]}"')
    print('COLORES_IMAGEN="' + " ".join([
        f"samurai={hexa(ajustar(a1, 0.78))}", f"sakura={hexa(acento)}", f"carp={hexa(acento2)}",
        f"crystal={hexa(acento3)}", f"violet={hexa(ajustar(a2, 0.65, 0.5))}", f"aqua={hexa(ajustar(a3, 0.6, 0.5))}",
        f"fuji={hexa(claro)}"]) + '"')


if __name__ == "__main__":
    main()
