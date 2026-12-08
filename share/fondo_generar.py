#!/usr/bin/env python3
"""Fondos ORIGINALES con los colores de tu paleta (ImageMagick, sin nada con copyright).

  fondo_generar.py <paleta.json> <salida.png> [estilo] [ancho alto] [kanji]
Estilos: degradado (manchas de color muy suaves), aurora (cortinas de luz), kanji (degradado + un kanji grande y tenue),
         noche (cielo oscuro con estrellas y un halo). Se dibuja pequeño y se amplía: rápido y sin escalones (con grano fino).
"""
import json, math, os, random, shutil, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta_formato import normalizar  # noqa: E402

ESTILOS = ("degradado", "aurora", "kanji", "noche", "ondas", "bokeh")


def colores(ruta):
    try:
        p = normalizar(json.load(open(ruta)), "dark")
    except (OSError, ValueError):
        p = {}
    c = lambda k, d: p.get(k) if isinstance(p.get(k), str) and p.get(k).startswith("#") else d
    return (c("surface", "#14121a"), c("primary", "#f457ac"), c("secondary", "#d6955c"), c("tertiary", "#8fd1c1"),
            c("surface_container_lowest", c("surface", "#0e0c12")))


def _rgb(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def _hex(t): return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in t)
def oscurecer(h, f): return _hex(tuple(v * (1 - f) for v in _rgb(h)))
def aclarar(h, f): return _hex(tuple(v + (255 - v) * f for v in _rgb(h)))
def mezcla(a, b, f): return _hex(tuple(x + (y - x) * f for x, y in zip(_rgb(a), _rgb(b))))
def es_claro(h): r, g, b = _rgb(h); return 0.299 * r + 0.587 * g + 0.114 * b > 140


def magick():
    return shutil.which("magick") or shutil.which("convert")


def generar(pal, salida, estilo="degradado", ancho=1920, alto=1080, kanji="色", semilla=None):
    m = magick()
    if not m:
        raise SystemExit("Falta ImageMagick (paquete imagemagick)")
    rnd = random.Random(semilla)
    fondo, c1, c2, c3, hondo = colores(pal)
    # la noche y la aurora siempre sobre oscuro (con una paleta de modo claro, el fondo de la paleta es claro)
    if estilo in ("aurora", "noche", "bokeh") and es_claro(fondo):
        fondo, hondo = oscurecer(c1, 0.86), oscurecer(c1, 0.93)
        c1, c2, c3 = aclarar(c1, 0.35), aclarar(c2, 0.35), aclarar(c3, 0.25)   # (en modo claro los acentos son oscuros)
    w, h = 320, max(1, round(320 * alto / ancho))          # se dibuja pequeño…
    dib = []
    if estilo in ("degradado", "kanji"):
        for c in (c1, c2, c3, c1):
            x, y, r = rnd.randint(0, w), rnd.randint(0, h), rnd.randint(w // 6, w // 3)
            dib += ["-fill", c, "-draw", f"circle {x},{y} {x + r},{y}"]
        blur = ["-blur", f"0x{w // 9}"]
    elif estilo == "aurora":
        # cortinas: muchas líneas finas y verticales a lo largo de una curva, estiradas hacia arriba
        for i, c in enumerate((c1, c2, c3)):
            base = h * (0.42 + 0.14 * i); fase = rnd.uniform(0, 6.28); amp = h * rnd.uniform(0.05, 0.1)
            for x in range(0, w, 2):
                y = int(base + amp * math.sin(x / w * 6.28 * rnd.uniform(0.9, 1.1) + fase))
                alto_raya = rnd.randint(h // 12, h // 5)
                dib += ["-fill", c, "-draw", f"line {x},{y} {x},{y - alto_raya}"]
        blur = ["-motion-blur", f"0x{h // 8}+270", "-blur", f"0x{max(1, w // 120)}"]
    elif estilo == "ondas":
        # colinas por capas (como los paisajes de macOS): de la más lejana (clara) a la más cercana (oscura), sin desenfocar
        capas = [aclarar(c3, 0.15), c2, c1, oscurecer(c1, 0.35), oscurecer(c1, 0.6)]
        for i, c in enumerate(capas):
            base = h * (0.38 + 0.12 * i); amp = h * rnd.uniform(0.03, 0.08); fase = rnd.uniform(0, 6.28); frec = rnd.uniform(0.7, 1.7)
            pts = [f"0,{h}"] + [f"{x},{base + amp * math.sin(x / w * 6.28 * frec + fase):.1f}" for x in range(0, w + 1, 4)] + [f"{w},{h}"]
            dib += ["-fill", c, "-draw", "polygon " + " ".join(pts)]
        blur = ["-blur", "0x0.8"]
    elif estilo == "bokeh":
        # luces desenfocadas de tus colores
        for _ in range(28):
            c = rnd.choice((c1, c2, c3)); x, y = rnd.randint(0, w), rnd.randint(0, h); rr = rnd.randint(w // 40, w // 9)
            dib += ["-fill", c + "%02x" % rnd.randint(45, 140), "-draw", f"circle {x},{y} {x + rr},{y}"]
        blur = ["-blur", f"0x{max(1, w // 200)}"]
    else:   # noche: halo y estrellas
        x, y = rnd.randint(w // 4, 3 * w // 4), rnd.randint(h // 5, h // 2)
        dib += ["-fill", c1, "-draw", f"circle {x},{y} {x + w // 7},{y}", "-fill", c3, "-draw", f"circle {x + w // 5},{y + h // 3} {x + w // 5 + w // 10},{y + h // 3}"]
        blur = ["-blur", f"0x{w // 10}"]
    # base: dos tonos (el desenfoque fuerte de degradado/aurora/noche borra el corte); ondas y bokeh casi no desenfocan,
    # así que un degradado suave (si no, se veía una raya a un tercio de la altura)
    if estilo == "ondas":
        base = [f"gradient:{mezcla(fondo, c3, 0.22)}-{mezcla(fondo, c2, 0.4)}"]
    elif estilo == "bokeh":
        base = [f"gradient:{hondo}-{mezcla(hondo, c1, 0.18)}"]
    else:
        base = [f"xc:{hondo}", "-fill", fondo, "-draw", f"rectangle 0,{h // 3} {w},{h}"]
    cmd = [m, "-size", f"{w}x{h}", *base, *dib, *blur,
           "-resize", f"{ancho}x{alto}!"]
    if estilo == "noche":   # estrellas a tamaño real
        for _ in range(140):
            sx, sy = rnd.randint(0, ancho), rnd.randint(0, int(alto * 0.75)); s = rnd.choice((1, 1, 1, 2))
            cmd += ["-fill", f"rgba(255,255,255,{rnd.uniform(0.25, 0.85):.2f})", "-draw", f"circle {sx},{sy} {sx + s},{sy}"]
    # 8 bits y sin canal alfa: con el grano, ImageMagick lo guardaba en RGBA de 16 bits (15 MB por fondo de 1080p, y el
    # selector tardaba ~50 ms en decodificar cada uno; 04/12/2026)
    fin = ["-attenuate", "0.12", "+noise", "Gaussian", "-alpha", "off", "-depth", "8", "-quality", "92", salida]   # grano fino: sin escalones en los degradados
    if estilo == "kanji":
        f = fuente_japonesa()
        texto = ["-gravity", "center", "-fill", "rgba(255,255,255,0.07)", *(["-font", f] if f else []), "-pointsize", str(alto // 2),
                 "-annotate", f"+{ancho // 6}+{alto // 12}", kanji or "色"]
        # sin una fuente japonesa (o si falla el texto) sale el degradado sin el kanji, nunca un error
        if subprocess.run(cmd + texto + fin, capture_output=True).returncode == 0:
            return salida
    subprocess.run(cmd + fin, check=True, capture_output=True)
    return salida


def fuente_japonesa():
    """Archivo de una fuente con japonés, o None (entonces sin «-font»: la de serie de ImageMagick)."""
    try:
        r = subprocess.run(["fc-list", ":lang=ja", "file"], capture_output=True, text=True, timeout=5)
        for l in r.stdout.splitlines():
            f = l.split(":")[0].strip()
            if f and os.path.isfile(f): return f
    except (OSError, subprocess.SubprocessError):
        pass
    return None


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) < 2: sys.exit(__doc__)
    est = a[2] if len(a) > 2 and a[2] in ESTILOS else "degradado"
    an = int(a[3]) if len(a) > 3 and a[3].isdigit() else 1920; al = int(a[4]) if len(a) > 4 and a[4].isdigit() else 1080
    print(generar(a[0], a[1], est, max(320, min(7680, an)), max(240, min(4320, al)), a[5] if len(a) > 5 else "色"))
