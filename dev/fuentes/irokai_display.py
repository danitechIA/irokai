"""Genera «Irokai Display»: la letra propia de Irokai para el reloj «Día».

Mayúsculas muy anchas, trazo fino y uniforme, formas geométricas y abiertas (la A sin travesaño, la E de tres barras
sueltas…). Diseño original de Irokai: se distribuye con la licencia OFL (share/fuentes/IrokaiDisplay-OFL.txt).
Uso: python3 dev/fuentes/irokai_display.py [carpeta]   → IrokaiDisplay.ttf (fina) e IrokaiDisplayBold.ttf (gruesa)
"""
import math, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

H, S, M = 700, 58, 70          # altura de las mayúsculas, grosor del trazo, margen a cada lado
G = 34                          # corte «de plantilla» en algunas uniones (H, D, B, P, R, U, N)
BOLD = False
W = 860                         # ancho normal de una letra


def area(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2


def horario(p):                 # TrueType: contornos exteriores en sentido horario
    return p if area(p) < 0 else p[::-1]


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]


def trazo(x0, y0, x1, y1, s=S):
    """Línea gruesa de (x0,y0) a (x1,y1), con los extremos cortados en horizontal (como en las letras geométricas)."""
    dx, dy = x1 - x0, y1 - y0
    if abs(dy) < 1e-6:
        return rect(min(x0, x1), y0 - s / 2, max(x0, x1), y0 + s / 2)
    k = s / 2 * math.hypot(dx, dy) / abs(dy)   # medio ancho horizontal para que el grosor real sea s
    return [(x0 - k, y0), (x0 + k, y0), (x1 + k, y1), (x1 - k, y1)]


def arco(cx, cy, rx, ry, a0, a1, s=S, n=48):
    """Arco de elipse (ángulos en grados, sentido antihorario de a0 a a1) con grosor s."""
    pasos = max(4, int(n * abs(a1 - a0) / 360))
    fuera = [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / pasos)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / pasos))) for i in range(pasos + 1)]
    dentro = [(cx + (rx - s) * math.cos(math.radians(a0 + (a1 - a0) * i / pasos)), cy + (ry - s) * math.sin(math.radians(a0 + (a1 - a0) * i / pasos))) for i in range(pasos + 1)]
    return fuera + dentro[::-1]


def anillo(cx, cy, rx, ry, s=S, n=64):
    """Elipse completa: dos contornos (fuera horario, dentro antihorario)."""
    fuera = [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]
    dentro = [(cx + (rx - s) * math.cos(2 * math.pi * i / n), cy + (ry - s) * math.sin(2 * math.pi * i / n)) for i in range(n)]
    return [("x", horario(fuera)), ("h", horario(dentro)[::-1])]


# Cada letra: (ancho del dibujo, función que devuelve contornos). x va de 0 al ancho; el margen se añade luego.
def letras():
    w, h, s, m, g = W, H, S, H / 2, G
    L = {}
    L["A"] = (w, lambda: [trazo(0, 0, w / 2, h), trazo(w / 2, h, w, 0)] + ([rect(w * .42, 0, w * .58, s * .75)] if BOLD else []))
    def panza(ancho, abajo, arriba):   # media elipse a la derecha entre dos barras horizontales (B, P, R)
        ry = (arriba - abajo) / 2; rx = min(ry, ancho * .45); x0 = ancho - rx
        return [rect(0, arriba - s, x0, arriba), rect(0, abajo, x0, abajo + s), arco(x0, abajo + ry, rx, ry, -90, 90)]
    L["B"] = (w * .85, lambda: [rect(0, 0, s, h - s - g)] + panza(w * .8, m - s / 2, h) + panza(w * .85, 0, m + s / 2))
    L["C"] = (w, lambda: [arco(w / 2, m, w / 2, m, 40, 320)])
    L["D"] = (w, lambda: [rect(0, 0, s, h - s - g), rect(0, h - s, w - m, h), rect(0, 0, w - m, s), arco(w - m, m, m, m, -90, 90)])
    L["E"] = (w * .8, lambda: [rect(0, h - s, w * .8, h), rect(0, m - s / 2, w * .62, m + s / 2), rect(0, 0, w * .8, s)])
    L["F"] = (w * .8, lambda: [rect(0, h - s, w * .8, h), rect(0, m - s / 2, w * .62, m + s / 2), rect(0, 0, s, m - s / 2 - 40)])
    L["G"] = (w, lambda: [arco(w / 2, m, w / 2, m, 40, 360), rect(w * .55, m - s / 2, w, m + s / 2)])
    L["H"] = (w, lambda: [rect(0, 0, s, h), rect(w - s, 0, w, h), rect(s + g, m - s / 2, w - s - g, m + s / 2)])
    L["I"] = (s, lambda: [rect(0, 0, s, h)])
    L["J"] = (w * .75, lambda: [rect(w * .75 - s, m, w * .75, h), arco(w * .375, m, w * .375, m, 180, 360)])
    L["K"] = (w * .85, lambda: [rect(0, 0, s, h), trazo(s + 60, m, w * .85, h), trazo(s + 60, m, w * .85, 0)])
    L["L"] = (w * .78, lambda: [rect(0, 0, s, h), rect(0, 0, w * .78, s)])
    L["M"] = (w * 1.15, lambda: [rect(0, 0, s, h), rect(w * 1.15 - s, 0, w * 1.15, h), trazo(s / 2, h, w * 1.15 / 2, h * .25), trazo(w * 1.15 / 2, h * .25, w * 1.15 - s / 2, h)])
    L["N"] = (w, lambda: [rect(0, 0, s, h - s - g), rect(w - s, 0, w, h), trazo(s / 2, h, w - s / 2, 0)])
    L["O"] = (w, lambda: anillo(w / 2, m, w / 2, m))
    L["P"] = (w * .85, lambda: [rect(0, 0, s, h - s - g)] + panza(w * .85, m - s / 2, h))
    L["Q"] = (w, lambda: anillo(w / 2, m, w / 2, m) + [trazo(w * .62, h * .3, w * .9, -40)])
    L["R"] = (w * .85, lambda: L["P"][1]() + [trazo(w * .45 + g, m - s / 2 - g, w * .85, 0)])
    L["S"] = (w * .9, lambda: [rect(0, h - s, w * .9, h), rect(0, m, s, h), rect(0, m - s / 2, w * .9, m + s / 2), rect(w * .9 - s, 0, w * .9, m), rect(0, 0, w * .9, s)])
    L["T"] = (w * .9, lambda: [rect(0, h - s, w * .9, h), rect(w * .45 - s / 2, 0, w * .45 + s / 2, h - s - 50)])
    L["U"] = (w, lambda: [rect(0, m, s, h), rect(w - s, m + g, w, h), arco(w / 2, m, w / 2, m, 180, 350)])
    L["V"] = (w, lambda: [trazo(0, h, w / 2, 0), trazo(w / 2, 0, w, h)])
    L["W"] = (w * 1.35, lambda: [trazo(0, h, w * .34, 0), trazo(w * .34, 0, w * .675, h * .7), trazo(w * .675, h * .7, w * 1.01, 0), trazo(w * 1.01, 0, w * 1.35, h)])
    L["X"] = (w * .9, lambda: [trazo(0, 0, w * .9, h), trazo(0, h, w * .9, 0)])
    L["Y"] = (w * .9, lambda: [trazo(0, h, w * .45, m), trazo(w * .45, m, w * .9, h), rect(w * .45 - s / 2, 0, w * .45 + s / 2, m)])
    L["Z"] = (w * .9, lambda: [rect(0, h - s, w * .9, h), trazo(w * .9 - 30, h - s, 30, s), rect(0, 0, w * .9, s)])
    # números (más estrechos, mismo trazo)
    n = w * .7
    L["0"] = (n, lambda: anillo(n / 2, m, n / 2, m))
    L["1"] = (s + 120, lambda: [rect(120, 0, 120 + s, h), trazo(0, h - 140, 120 + s / 2, h)])
    L["2"] = (n, lambda: [rect(0, h - s, n, h), rect(n - s, m, n, h), rect(0, m - s / 2, n, m + s / 2), rect(0, 0, s, m), rect(0, 0, n, s)])
    L["3"] = (n, lambda: [rect(0, h - s, n, h), rect(n - s, 0, n, h), rect(n * .25, m - s / 2, n, m + s / 2), rect(0, 0, n, s)])
    L["4"] = (n, lambda: [rect(0, m - s / 2, s, h), rect(0, m - s / 2, n, m + s / 2), rect(n - s, 0, n, h)])
    L["5"] = (n, lambda: L["S"][1]() if False else [rect(0, h - s, n, h), rect(0, m, s, h), rect(0, m - s / 2, n, m + s / 2), rect(n - s, 0, n, m), rect(0, 0, n, s)])
    L["6"] = (n, lambda: [rect(0, h - s, n, h), rect(0, 0, s, h), rect(0, m - s / 2, n, m + s / 2), rect(n - s, 0, n, m), rect(0, 0, n, s)])
    L["7"] = (n, lambda: [rect(0, h - s, n, h), rect(n - s, 0, n, h)])
    L["8"] = (n, lambda: [rect(0, h - s, n, h), rect(0, 0, s, h), rect(n - s, 0, n, h), rect(0, m - s / 2, n, m + s / 2), rect(0, 0, n, s)])
    L["9"] = (n, lambda: [rect(0, h - s, n, h), rect(0, m, s, h), rect(n - s, 0, n, h), rect(0, m - s / 2, n, m + s / 2), rect(0, 0, n, s)])
    L["-"] = (300, lambda: [rect(0, m - s / 2, 300, m + s / 2)])
    L[":"] = (s, lambda: [rect(0, 120, s, 120 + s), rect(0, h - 120 - s, s, h - 120)])
    L["."] = (s, lambda: [rect(0, 0, s, s)])
    L[","] = (s, lambda: [trazo(s / 2, s, 0, -110)])
    L["·"] = (s, lambda: [rect(0, m - s / 2, s, m + s / 2)])
    L["/"] = (420, lambda: [trazo(0, -40, 420, h + 40)])
    return L


ACENTOS = {"Á": "A", "É": "E", "Í": "I", "Ó": "O", "Ú": "U", "Ñ": "N", "Ü": "U", "Ç": "C"}


def construir(salida, familia="Irokai Display", grosor=58, bold=False):
    global S, BOLD
    S, BOLD = grosor, bold
    ps = familia.replace(" ", "")
    L = letras()
    orden = [".notdef", "space"] + [f"g{ord(c):04X}" for c in list(L) + list(ACENTOS)]
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(orden)
    cmap, glifos, metricas = {32: "space"}, {}, {}
    vacio = TTGlyphPen(None).glyph()
    glifos[".notdef"] = vacio; metricas[".notdef"] = (W // 2, 0)
    glifos["space"] = vacio; metricas["space"] = (380, 0)

    def dibujar(contornos, dx):
        pen = TTGlyphPen(None)
        for c in contornos:
            if isinstance(c, tuple) and c[0] in ("x", "h"):
                pts = c[1]
            else:
                pts = horario(c)
            pen.moveTo((round(pts[0][0] + dx), round(pts[0][1])))
            for x, y in pts[1:]:
                pen.lineTo((round(x + dx), round(y)))
            pen.closePath()
        return pen.glyph()

    def plano(cs):   # anillo() devuelve una lista de pares: aplanarla con los demás contornos
        out = []
        for c in cs:
            out.append(c)
        return out

    todos = dict(L)
    for c, base in ACENTOS.items():
        ancho, f = L[base]
        def marca(ancho=ancho, f=f, c=c):
            cs = f()
            cx = ancho / 2
            if c == "Ñ": cs = cs + [rect(cx - 160, H + 70, cx + 160, H + 70 + S)]
            elif c == "Ü": cs = cs + [rect(cx - 140, H + 70, cx - 140 + S, H + 70 + S), rect(cx + 140 - S, H + 70, cx + 140, H + 70 + S)]
            elif c == "Ç": cs = cs + [trazo(cx, 0, cx - 60, -150)]
            else: cs = cs + [trazo(cx - 40, H + 60, cx + 90, H + 190)]
            return cs
        todos[c] = (ancho, marca)
    for c, (ancho, f) in todos.items():
        nombre = f"g{ord(c):04X}"
        glifos[nombre] = dibujar(plano(f()), M)
        metricas[nombre] = (round(ancho + 2 * M), M)
        cmap[ord(c)] = nombre
        if c.isalpha() and c.lower() != c:
            cmap[ord(c.lower())] = nombre   # minúsculas = mayúsculas (el reloj escribe en mayúsculas)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glifos)
    fb.setupHorizontalMetrics(metricas)
    fb.setupHorizontalHeader(ascent=950, descent=-250)
    fb.setupNameTable({"familyName": familia, "styleName": "Regular", "uniqueFontIdentifier": familia + " Regular 1.0",
                       "fullName": familia + " Regular", "psName": ps + "-Regular", "version": "Version 1.000",
                       "copyright": "Copyright 2026 The Irokai Display Project Authors",
                       "licenseDescription": "This Font Software is licensed under the SIL Open Font License, Version 1.1.",
                       "licenseInfoURL": "https://openfontlicense.org"})
    fb.setupOS2(sTypoAscender=950, sTypoDescender=-250, usWinAscent=950, usWinDescent=250, sCapHeight=H, sxHeight=H, fsType=0)
    fb.setupPost()
    fb.save(salida)


if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else "."
    construir(f"{d}/IrokaiDisplay.ttf")                                         # fina (tipo THURSDAY / SUNDAY)
    construir(f"{d}/IrokaiDisplayBold.ttf", "Irokai Display Bold", 150, True)   # gruesa (tipo FRIDAY)
