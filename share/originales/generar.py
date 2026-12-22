#!/usr/bin/env python3
"""色界 Irokai Originals: wallpapers generated from code (original art, free of third-party rights).

Usage: generar.py <wallpapers folder> [--solo category] [--sin-animados] [--rapido]
Creates <wallpapers folder>/<category>/irokai-<category>-N.png and animados/irokai-*.mp4
Needs: python3, rsvg-convert (librsvg), ffmpeg (for the animated ones).
"""
import math, os, random, shutil, subprocess, sys, tempfile, concurrent.futures as cf

W, H = 2560, 1440
ARGS = sys.argv[1:]
DEST = os.path.expanduser(ARGS[0]) if ARGS and not ARGS[0].startswith("--") else os.path.expanduser("~/Imágenes/Wallpapers")
SOLO = ARGS[ARGS.index("--solo") + 1] if "--solo" in ARGS else None
RAPIDO = "--rapido" in ARGS
FUENTE_JP = "Noto Serif CJK JP, Source Han Serif JP"   # same typeface: Noto (full CJK) or Adobe (Japanese only, 7 times lighter)


# ───────────────────────────── SVG helpers ─────────────────────────────
def svg(cuerpo, defs="", w=W, h=H):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{defs}</defs>{cuerpo}</svg>')

def lin(id_, paradas, x2=0, y2=1):
    return (f'<linearGradient id="{id_}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
            + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, *r in paradas for a in [r[0] if r else 1])
            + "</linearGradient>")

def rad(id_, paradas, cx=.5, cy=.5, r=.5):
    return (f'<radialGradient id="{id_}" cx="{cx}" cy="{cy}" r="{r}">'
            + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, *rr in paradas for a in [rr[0] if rr else 1])
            + "</radialGradient>")

def blur(id_, sd):
    return f'<filter id="{id_}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{sd}"/></filter>'

def ruido(id_, op=.06, freq=.9):
    return (f'<filter id="{id_}"><feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="2" stitchTiles="stitch"/>'
            f'<feColorMatrix type="saturate" values="0"/><feComponentTransfer><feFuncA type="linear" slope="{op}"/></feComponentTransfer>'
            f'<feComposite in2="SourceGraphic" operator="in"/></filter>')

def grano(op=.05):
    return f'<rect width="100%" height="100%" filter="url(#grano)" opacity="1"/>', ruido("grano", op)

def cordillera(rnd, base, amp, rugos, color, op=1, picos=6, w=W):
    pts = []
    fases = [rnd.uniform(0, 6.28) for _ in range(4)]
    for i in range(0, w + 21, 20):
        t = i / w
        y = base - amp * (0.55 * abs(math.sin(t * picos * 1.3 + fases[0])) + 0.3 * math.sin(t * picos * 3.1 + fases[1]) ** 2
                          + rugos * math.sin(t * 47 + fases[2]) * math.sin(t * 13 + fases[3]))
        pts.append(f"{i},{y:.1f}")
    return f'<polygon points="0,{H} {" ".join(pts)} {w},{H}" fill="{color}" opacity="{op}"/>'

def estrellas(rnd, n, ymax, color="#fff", rmax=2.6):
    return "".join(f'<circle cx="{rnd.uniform(0, W):.0f}" cy="{rnd.uniform(0, ymax):.0f}" r="{rnd.uniform(.6, rmax):.1f}" '
                   f'fill="{color}" opacity="{rnd.uniform(.2, .9):.2f}"/>' for _ in range(n))

def kanji_vertical(texto, x, y, tam, color, op=.9):
    return "".join(f'<text x="{x}" y="{y + i * tam * 1.12:.0f}" font-family="{FUENTE_JP}" font-weight="900" font-size="{tam}" '
                   f'fill="{color}" opacity="{op}" text-anchor="middle">{c}</text>' for i, c in enumerate(texto))

def hanko(x, y, tam, char, color="#C62828"):
    return (f'<rect x="{x - tam / 2}" y="{y}" width="{tam}" height="{tam}" rx="{tam * .12}" fill="{color}" opacity=".9"/>'
            f'<text x="{x}" y="{y + tam * .74}" font-family="{FUENTE_JP}" font-weight="900" font-size="{tam * .62}" fill="#F3EEE4" text-anchor="middle">{char}</text>')


# ───────────────────────────── styles ─────────────────────────────
def japon(v, rnd):
    paletas = [("#F1EADB", "#D9CFBC", "#1A1A1A", "#C62828"), ("#14141A", "#22222C", "#E8E2D4", "#D32F2F"), ("#E7C9A0", "#C9643E", "#2B1E1A", "#8E1B1B")]
    papel, papel2, tinta, rojo = paletas[v % 3]
    g, gd = grano(.07)
    defs = lin("cielo", [(0, papel), (1, papel2)]) + gd + blur("b8", 8) + blur("b30", 30)
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>'
    sx, sy, sr = rnd.choice([W * .68, W * .32, W * .72]), H * .36, rnd.choice([260, 320, 380])
    c += f'<circle cx="{sx}" cy="{sy}" r="{sr}" fill="{rojo}" opacity=".93"/>'
    for k in range(5):
        op = .16 + k * .17
        c += f'<g filter="url(#b{30 if k < 2 else 8})">' + cordillera(rnd, H * (.55 + k * .09), H * (.28 - k * .035), .04, tinta, op, picos=rnd.uniform(3, 7)) + "</g>"
    for _ in range(rnd.randint(5, 9)):   # birds
        bx, by, s = rnd.uniform(W * .2, W * .8), rnd.uniform(H * .12, H * .35), rnd.uniform(10, 22)
        c += f'<path d="M{bx - s},{by} q{s / 2},{-s / 2} {s},0 q{s / 2},{-s / 2} {s},0" stroke="{tinta}" stroke-width="3" fill="none" opacity=".8"/>'
    texto = rnd.choice(["静寂", "武士道", "一期一会", "無心", "侘寂"])
    kx = W * .1 if sx > W / 2 else W * .9
    c += kanji_vertical(texto, kx, H * .2, 120, tinta, .85) + hanko(kx, H * .2 + len(texto) * 134 + 10, 90, "色", rojo) + g
    return svg(c, defs)


def sakura(v, rnd):
    cielos = [("#1C1626", "#4B2E4F", "#C77C95"), ("#FBE4EA", "#F3B6C6", "#E99AB2"), ("#20253A", "#3C3B63", "#8E7BB5")]
    a, b, cc = cielos[v % 3]
    oscuro = v % 3 != 1
    flor = ["#F7C6D4", "#EFA3BA", "#FFE3EC", "#E58AA6"]
    rama = "#2A1A20" if oscuro else "#5A3A3A"
    g, gd = grano(.04)
    defs = lin("cielo", [(0, a), (.6, b), (1, cc)]) + blur("b4", 4) + blur("b20", 20) + gd
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>'
    if oscuro:
        c += estrellas(rnd, 160, H * .6)
        c += f'<circle cx="{W * .76}" cy="{H * .26}" r="150" fill="#FBEFE6" opacity=".95"/><circle cx="{W * .76}" cy="{H * .26}" r="420" fill="#FBEFE6" opacity=".07" filter="url(#b20)"/>'
    out = []
    def ramaf(x, y, ang, L, ancho, d):
        if d == 0 or L < 25: return
        x2, y2 = x + math.cos(ang) * L, y + math.sin(ang) * L
        cx_, cy_ = (x + x2) / 2 + rnd.uniform(-L, L) * .2, (y + y2) / 2 + rnd.uniform(-L, L) * .2
        out.append(f'<path d="M{x:.0f},{y:.0f} Q{cx_:.0f},{cy_:.0f} {x2:.0f},{y2:.0f}" stroke="{rama}" stroke-width="{ancho:.1f}" fill="none" stroke-linecap="round"/>')
        if d <= 3:
            for _ in range(rnd.randint(4, 9)):
                t = rnd.random(); bx, by = x + (x2 - x) * t + rnd.uniform(-45, 45), y + (y2 - y) * t + rnd.uniform(-45, 45)
                r = rnd.uniform(14, 30); col = rnd.choice(flor); rot = rnd.uniform(0, 72)
                pet = "".join(f'<ellipse cy="{-r * .6:.1f}" rx="{r * .42:.1f}" ry="{r * .62:.1f}" fill="{col}" transform="rotate({k * 72})"/>' for k in range(5))
                out.append(f'<g transform="translate({bx:.0f},{by:.0f}) rotate({rot:.0f})">{pet}<circle r="{r * .2:.1f}" fill="#F6D57A"/></g>')
        for _ in range(2 if d > 2 else rnd.randint(1, 3)):
            ramaf(x2, y2, ang + rnd.uniform(-.65, .65), L * rnd.uniform(.6, .78), ancho * .66, d - 1)
    lado = v % 2
    ramaf(-40 if lado == 0 else W + 40, H * .12, .25 if lado == 0 else math.pi - .25, 560, 50, 6)
    ramaf(-40 if lado == 0 else W + 40, H * .55, -.15 if lado == 0 else math.pi + .15, 380, 30, 5)
    c += "".join(out)
    for _ in range(90):
        x, y, s, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(8, 18), rnd.uniform(0, 360)
        c += (f'<path d="M0,0 C{s},{-s * .6} {s * 1.6},{s * .4} 0,{s * 1.4} C{-s * 1.6},{s * .4} {-s},{-s * .6} 0,0Z" fill="{rnd.choice(flor)}" '
              f'opacity="{rnd.uniform(.4, .9):.2f}" transform="translate({x:.0f},{y:.0f}) rotate({r:.0f})"/>')
    c += kanji_vertical("桜", W * (.88 if lado == 0 else .12), H * .78, 150, "#FFF4F7" if oscuro else "#5A2A3A", .85) + g
    return svg(c, defs)


def shonen_pop(v, rnd):
    """Action-manga pop art: diagonals, giant halftone and sound effects (no characters)."""
    combos = [("#3B1466", "#F2C230", "#E9407A"), ("#0E5C4A", "#F25CA2", "#F6E05E"), ("#1B1035", "#33E1C1", "#F76E3C")]
    c1, c2, c3 = combos[v % 3]
    defs = blur("b3", 3)
    c = f'<rect width="{W}" height="{H}" fill="{c1}"/>'
    c += f'<polygon points="{W * .42},0 {W},0 {W},{H} {W * .18},{H}" fill="{c2}"/>'
    for yy in range(-40, H + 40, 46):          # giant halftone growing diagonally
        for xx in range(-40, W + 40, 46):
            t = (xx / W + yy / H) / 2
            r = 3 + 17 * abs(math.sin(t * math.pi * 1.4))
            c += f'<circle cx="{xx + (23 if (yy // 46) % 2 else 0)}" cy="{yy}" r="{r:.1f}" fill="{c1 if xx > W * .42 - (yy / H) * W * .24 else c2}" opacity=".35"/>'
    cx, cy = W * rnd.uniform(.55, .65), H * .5    # burst
    pts = []
    for k in range(48):
        a = k / 48 * 6.283; rr = (520 if k % 2 else 300) + rnd.uniform(-40, 40)
        pts.append(f"{cx + math.cos(a) * rr:.0f},{cy + math.sin(a) * rr * .8:.0f}")
    c += f'<polygon points="{" ".join(pts)}" fill="{c3}" stroke="#111" stroke-width="12"/>'
    sfx = ["ドーン!", "ズバッ!", "バーン!"][v % 3]
    c += (f'<text x="{cx}" y="{cy + 70}" font-family="{FUENTE_JP}" font-weight="900" font-size="160" fill="#FFFFFF" stroke="#111" stroke-width="14" '
          f'paint-order="stroke" text-anchor="middle" transform="rotate(-8 {cx} {cy}) skewX(-12)">{sfx}</text>')
    for i in range(14):                        # exclamation marks flying diagonally (generic sound effect)
        x = W * .04 + i * W * .028 + rnd.uniform(-20, 20); y = H * .12 + i * H * .06
        t = 70 + i * 6
        c += (f'<text x="{x:.0f}" y="{y:.0f}" font-family="{FUENTE_JP}" font-weight="900" font-size="{t}" fill="{c2 if i % 2 else c3}" stroke="#111" '
              f'stroke-width="8" paint-order="stroke" transform="rotate({rnd.uniform(-18, 6):.0f} {x:.0f} {y:.0f})">!</text>')
    for _ in range(26):                        # sparkles
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(10, 26)
        c += f'<path d="M{x},{y - r} L{x + r * .25},{y - r * .25} L{x + r},{y} L{x + r * .25},{y + r * .25} L{x},{y + r} L{x - r * .25},{y + r * .25} L{x - r},{y} L{x - r * .25},{y - r * .25}Z" fill="#FFF7D6"/>'
    c += f'<rect x="24" y="24" width="{W - 48}" height="{H - 48}" fill="none" stroke="#111" stroke-width="20"/>'
    return svg(c, defs)


def shonen(v, rnd):
    if v >= 3:
        return shonen_pop(v, rnd)
    fondos = [("#0A0A0A", "#C62828", "#F2F2F2"), ("#120A1E", "#D4A72C", "#EDE6FF"), ("#F1EEE8", "#B71C1C", "#111111")]
    bg, ac, fg = fondos[v % 3]
    defs = rad("foco", [(0, ac, .55), (.55, bg, 0)], .5, .55, .6) + blur("b3", 3)
    c = f'<rect width="{W}" height="{H}" fill="{bg}"/><rect width="{W}" height="{H}" fill="url(#foco)"/>'
    cx, cy = W * .5, H * .55
    for i in range(150):   # speed lines 集中線
        a = rnd.uniform(0, 6.283); r1 = rnd.uniform(330, 520); r2 = 2600; w = rnd.uniform(2, 14)
        a2 = a + w / r2
        c += f'<polygon points="{cx + math.cos(a) * r1:.0f},{cy + math.sin(a) * r1:.0f} {cx + math.cos(a) * r2:.0f},{cy + math.sin(a) * r2:.0f} {cx + math.cos(a2) * r2:.0f},{cy + math.sin(a2) * r2:.0f}" fill="{fg}" opacity="{rnd.uniform(.12, .5):.2f}"/>'
    for yy in range(0, H, 34):   # dot halftone
        for xx in range(0, W, 34):
            d = math.hypot(xx - cx, yy - cy) / 1500
            if d > .45:
                c += f'<circle cx="{xx + (17 if (yy // 34) % 2 else 0)}" cy="{yy}" r="{min(9, (d - .45) * 22):.1f}" fill="{fg}" opacity=".18"/>'
    for _ in range(rnd.randint(7, 11)):   # intensity kanji
        x, y, t, rot = rnd.uniform(W * .05, W * .95), rnd.uniform(H * .12, H * .92), rnd.uniform(110, 230), rnd.uniform(-14, 14)
        if abs(x - cx) < 360 and abs(y - cy) < 260: continue
        c += (f'<text x="{x:.0f}" y="{y:.0f}" font-family="{FUENTE_JP}" font-weight="900" font-size="{t:.0f}" fill="{ac}" stroke="{bg}" stroke-width="10" '
              f'paint-order="stroke" transform="rotate({rot:.0f} {x:.0f} {y:.0f}) skewX(-10)">{rnd.choice(["激", "熱", "闘", "!"])}</text>')
    c += f'<text x="{cx}" y="{cy + 70}" font-family="{FUENTE_JP}" font-weight="900" font-size="230" fill="{fg}" text-anchor="middle" stroke="{bg}" stroke-width="14" paint-order="stroke">色界</text>'
    return svg(c, defs)


def manga(v, rnd):
    bg, fg = ("#F4F1EA", "#111111") if v % 2 == 0 else ("#0D0D0D", "#EDEDED")
    c = f'<rect width="{W}" height="{H}" fill="{bg}"/>'
    # panels
    cols = [0, rnd.uniform(.3, .45), rnd.uniform(.6, .72), 1]
    gut = 26
    for i in range(3):
        x0, x1 = W * cols[i] + gut, W * cols[i + 1] - gut
        partes = [0, rnd.uniform(.35, .65), 1] if i != 1 else [0, 1]
        for j in range(len(partes) - 1):
            y0, y1 = H * partes[j] + gut, H * partes[j + 1] - gut
            cxp, cyp = (x0 + x1) / 2, (y0 + y1) / 2
            c += f'<clipPath id="p{i}{j}"><rect x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}"/></clipPath><g clip-path="url(#p{i}{j})">'
            tipo = rnd.choice(["rayos", "trama", "lluvia"])
            if tipo == "rayos":
                for _ in range(90):
                    a = rnd.uniform(0, 6.283); r1 = rnd.uniform(60, 180)
                    c += f'<line x1="{cxp + math.cos(a) * r1:.0f}" y1="{cyp + math.sin(a) * r1:.0f}" x2="{cxp + math.cos(a) * 2000:.0f}" y2="{cyp + math.sin(a) * 2000:.0f}" stroke="{fg}" stroke-width="{rnd.uniform(1, 6):.1f}"/>'
            elif tipo == "trama":
                for yy in range(int(y0), int(y1), 22):
                    for xx in range(int(x0), int(x1), 22):
                        r = 8 * (yy - y0) / max(1, (y1 - y0))
                        c += f'<circle cx="{xx}" cy="{yy}" r="{r:.1f}" fill="{fg}"/>'
            else:
                for _ in range(140):
                    xx = rnd.uniform(x0, x1); yy = rnd.uniform(y0, y1)
                    c += f'<line x1="{xx:.0f}" y1="{yy:.0f}" x2="{xx - 40:.0f}" y2="{yy + 120:.0f}" stroke="{fg}" stroke-width="2" opacity=".7"/>'
            c += f'</g><rect x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}" fill="none" stroke="{fg}" stroke-width="7"/>'
    c += f'<text x="{W * .5}" y="{H * .56}" font-family="{FUENTE_JP}" font-weight="900" font-size="200" fill="{bg}" stroke="{fg}" stroke-width="12" paint-order="stroke" text-anchor="middle">{rnd.choice(["ドン!", "バン!", "漫画"])}</text>'
    return svg(c)


def anime(v, rnd):
    cielos = [("#2E6FD8", "#6FB3F2", "#CDE9FB"), ("#2B2350", "#D9677A", "#F8B36B"), ("#071230", "#1D3B78", "#4C6FB0")]
    a, b, cc = cielos[v % 3]
    noche = v % 3 == 2
    defs = lin("cielo", [(0, a), (.65, b), (1, cc)]) + blur("b6", 6) + blur("b18", 18) + blur("b60", 60)
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>'
    if noche:
        c += estrellas(rnd, 260, H * .8)
        c += f'<path d="M{W * .2},{H * .15} L{W * .8},{H * .28}" stroke="#fff" stroke-width="3" opacity=".5"/>'
    else:
        c += f'<circle cx="{W * .82}" cy="{H * .2}" r="110" fill="#FFF8E0" filter="url(#b18)"/><circle cx="{W * .82}" cy="{H * .2}" r="500" fill="#FFF3C4" opacity=".25" filter="url(#b60)"/>'
        for _ in range(7):   # cumulus clouds
            cx_, cy_, s = rnd.uniform(0, W), rnd.uniform(H * .25, H * .62), rnd.uniform(.8, 1.7)
            nube = "".join(f'<circle cx="{cx_ + rnd.uniform(-260, 260) * s:.0f}" cy="{cy_ + rnd.uniform(-90, 40) * s:.0f}" r="{rnd.uniform(80, 170) * s:.0f}" fill="#FFFFFF"/>' for _ in range(14))
            c += f'<g opacity=".93" filter="url(#b6)">{nube}</g>'
        c += f'<path d="M{W * .05},{H * .3} L{W * .6},{H * .12}" stroke="#fff" stroke-width="4" opacity=".7"/>'
    sil = "#0C1020" if not noche else "#03050C"
    for k, px in enumerate([W * .18, W * .55, W * .9]):   # poles and wires
        c += f'<rect x="{px}" y="{H * .32}" width="16" height="{H}" fill="{sil}"/><rect x="{px - 70}" y="{H * .36}" width="156" height="12" fill="{sil}"/><rect x="{px - 50}" y="{H * .42}" width="116" height="10" fill="{sil}"/>'
    for yoff in (0, 24, 56, 80):
        c += f'<path d="M0,{H * .38 + yoff} Q{W * .37},{H * .5 + yoff} {W * .55},{H * .37 + yoff} T{W},{H * .4 + yoff}" stroke="{sil}" stroke-width="3" fill="none"/>'
    c += cordillera(rnd, H * .93, 60, .05, sil, 1, picos=9)
    return svg(c, defs)


def lofi(v, rnd):
    cielos = [("#1B1433", "#4A2F6B", "#B66A9A"), ("#0F1A2E", "#27466B", "#6E8FB5"), ("#2A1B2E", "#7A3E5C", "#F2A07B")]
    a, b, cc = cielos[v % 3]
    defs = lin("cielo", [(0, a), (.7, b), (1, cc)]) + blur("b10", 10) + blur("b40", 40)
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>' + estrellas(rnd, 120, H * .5)
    c += f'<circle cx="{W * .3}" cy="{H * .26}" r="95" fill="#F7E7D0"/><circle cx="{W * .3}" cy="{H * .26}" r="300" fill="#F7E7D0" opacity=".12" filter="url(#b40)"/>'
    x = 0
    while x < W:   # city with lit windows
        w = rnd.uniform(90, 220); h = rnd.uniform(H * .18, H * .55)
        c += f'<rect x="{x:.0f}" y="{H - h:.0f}" width="{w:.0f}" height="{h:.0f}" fill="#120C1E"/>'
        for wy in range(int(H - h + 20), H - 20, 34):
            for wx in range(int(x + 14), int(x + w - 14), 26):
                if rnd.random() < .3:
                    c += f'<rect x="{wx}" y="{wy}" width="12" height="18" fill="{rnd.choice(["#FFD39A", "#FFB3C7", "#9AD8FF"])}" opacity="{rnd.uniform(.5, .95):.2f}"/>'
        x += w + rnd.uniform(4, 20)
    # window frame in the foreground
    c += f'<rect x="0" y="0" width="{W}" height="{H}" fill="none" stroke="#0A0710" stroke-width="140"/>'
    c += f'<rect x="{W / 2 - 30}" y="0" width="60" height="{H}" fill="#0A0710"/><rect x="0" y="{H * .62}" width="{W}" height="40" fill="#0A0710"/>'
    c += f'<path d="M{W * .08},{H} q40,-220 120,-300 q-20,120 30,300 z M{W * .12},{H} q90,-160 220,-200 q-90,90 -110,200 z" fill="#0A0710"/>'
    for _ in range(160):   # rain on the glass
        xx, yy = rnd.uniform(0, W), rnd.uniform(0, H)
        c += f'<line x1="{xx:.0f}" y1="{yy:.0f}" x2="{xx - 6:.0f}" y2="{yy + rnd.uniform(20, 60):.0f}" stroke="#CFE3FF" stroke-width="2" opacity=".25"/>'
    c += f'<text x="{W * .88}" y="{H * .2}" font-family="{FUENTE_JP}" font-weight="700" font-size="90" fill="#F7E7D0" opacity=".8" text-anchor="middle">夜</text>'
    return svg(c, defs)


def retro(v, rnd):
    cielos = [("#120326", "#5B0F5E", "#FF4F8B"), ("#04102A", "#2A1052", "#FF7A3D"), ("#0B0018", "#3A0A5E", "#00E5FF")]
    a, b, cc = cielos[v % 3]
    defs = lin("cielo", [(0, a), (.75, b), (1, cc)]) + lin("sol", [(0, "#FFE66D"), (1, "#FF2A6D")]) + blur("b30", 30) + blur("b6", 6)
    hz = H * .6
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>' + estrellas(rnd, 200, hz * .8)
    sr = 330
    c += f'<circle cx="{W / 2}" cy="{hz - 110}" r="{sr + 60}" fill="#FF2A6D" opacity=".35" filter="url(#b30)"/>'
    c += f'<clipPath id="sc"><circle cx="{W / 2}" cy="{hz - 110}" r="{sr}"/></clipPath><g clip-path="url(#sc)"><rect x="{W / 2 - sr}" y="{hz - 110 - sr}" width="{2 * sr}" height="{2 * sr}" fill="url(#sol)"/>'
    for i in range(9):
        c += f'<rect x="{W / 2 - sr}" y="{hz - 110 + i * 34:.0f}" width="{2 * sr}" height="{4 + i * 3}" fill="{b}"/>'
    c += "</g>" + cordillera(rnd, hz + 6, 230, .02, "#1A0630", 1, picos=4)
    c += f'<rect x="0" y="{hz}" width="{W}" height="{H - hz}" fill="#0A0014"/>'
    grid = "#FF2A6D" if v % 3 != 2 else "#00E5FF"
    for i in range(-24, 25):
        c += f'<line x1="{W / 2 + i * 40}" y1="{hz}" x2="{W / 2 + i * 420}" y2="{H}" stroke="{grid}" stroke-width="2.5" opacity=".75"/>'
    for k in range(1, 18):
        y = hz + (H - hz) * (k / 17) ** 2.2
        c += f'<line x1="0" y1="{y:.0f}" x2="{W}" y2="{y:.0f}" stroke="{grid}" stroke-width="{1 + k * .15:.1f}" opacity=".75"/>'
    c += f'<rect x="0" y="{hz - 4}" width="{W}" height="8" fill="{grid}" filter="url(#b6)"/>'
    return svg(c, defs)


def pixel(v, rnd):
    """Paints at 320×180 and scales ×8 without smoothing."""
    pw, ph = 320, 180
    paletas = [["#1B1F3B", "#2E3A6E", "#4A5FA8", "#F2C14E", "#2D5A3D", "#1E3B2A", "#A1E8AF"],
               ["#2B0F2E", "#6B1E4A", "#E0566E", "#FFD37A", "#3A2A4A", "#22182E", "#FFB3C1"],
               ["#0E2433", "#145A6E", "#37A6B8", "#F7F3D0", "#1F4B3A", "#123024", "#C7F5E8"]]
    p = paletas[v % 3]
    rects = []
    bandas = [p[0], p[1], p[2]]
    for i, col in enumerate(bandas):
        rects.append(f'<rect x="0" y="{i * 30}" width="{pw}" height="{ph}" fill="{col}"/>')
    for _ in range(40):
        rects.append(f'<rect x="{rnd.randrange(pw)}" y="{rnd.randrange(60)}" width="1" height="1" fill="#FFFFFF"/>')
    rects.append(f'<rect x="{230}" y="{30}" width="18" height="18" fill="{p[3]}"/><rect x="{226}" y="{34}" width="26" height="10" fill="{p[3]}"/>')
    for capa, (col, base, amp) in enumerate([(p[4], 120, 40), (p[5], 140, 26)]):
        f1 = rnd.uniform(0, 6)
        for x in range(pw):
            y = int(base - amp * abs(math.sin(x / 37 + f1)) - 6 * math.sin(x / 9 + f1))
            rects.append(f'<rect x="{x}" y="{y}" width="1" height="{ph - y}" fill="{col}"/>')
    for _ in range(18):   # trees
        x = rnd.randrange(0, pw); y = rnd.randrange(150, 170)
        for k in range(6):
            rects.append(f'<rect x="{x - k // 2}" y="{y - 10 + k * 2}" width="{1 + k}" height="2" fill="{p[5]}"/>')
    for _ in range(12):   # fireflies
        rects.append(f'<rect x="{rnd.randrange(pw)}" y="{rnd.randrange(110, 175)}" width="1" height="1" fill="{p[6]}"/>')
    return svg("".join(rects), w=pw, h=ph)


def mecha(v, rnd):
    bgs = [("#140A24", "#2A1150", "#7CFC00"), ("#0A0F14", "#14303A", "#FF5F1F"), ("#120814", "#3B0E3E", "#36F1CD")]
    a, b, ac = bgs[v % 3]
    defs = rad("fondo", [(0, b), (1, a)], .5, .5, .8) + blur("b4", 4)
    c = f'<rect width="{W}" height="{H}" fill="url(#fondo)"/>'
    s = 46
    for row in range(int(H / (s * 1.5)) + 2):   # hex grid
        for col in range(int(W / (s * 1.732)) + 2):
            x = col * s * 1.732 + (s * .866 if row % 2 else 0); y = row * s * 1.5
            pts = " ".join(f"{x + s * math.cos(math.radians(60 * k + 30)):.0f},{y + s * math.sin(math.radians(60 * k + 30)):.0f}" for k in range(6))
            op = .05 + (.25 if rnd.random() < .04 else 0)
            c += f'<polygon points="{pts}" fill="{ac if op > .2 else "none"}" fill-opacity="{op * .5:.2f}" stroke="{ac}" stroke-opacity="{op:.2f}" stroke-width="2"/>'
    cx, cy = W * .5, H * .5
    for r, gap in [(420, 40), (360, 12), (300, 70), (520, 6)]:   # HUD rings
        circ = 2 * math.pi * r
        c += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{ac}" stroke-width="{rnd.choice([3, 6, 10])}" stroke-dasharray="{circ / gap:.0f} {circ / gap * .4:.0f}" opacity=".6" transform="rotate({rnd.uniform(0, 360):.0f} {cx} {cy})"/>'
    c += f'<rect x="0" y="{H * .86}" width="{W}" height="60" fill="{ac}" opacity=".85"/>'
    for i in range(0, W, 90):
        c += f'<polygon points="{i},{H * .86} {i + 45},{H * .86} {i + 15},{H * .86 + 60} {i - 30},{H * .86 + 60}" fill="{a}"/>'
    c += f'<text x="{cx}" y="{cy + 50}" font-family="{FUENTE_JP}" font-weight="900" font-size="150" fill="{ac}" text-anchor="middle" filter="url(#b4)" opacity=".6">起動</text>'
    c += f'<text x="{cx}" y="{cy + 50}" font-family="{FUENTE_JP}" font-weight="900" font-size="150" fill="#F2F2F2" text-anchor="middle">起動</text>'
    c += f'<text x="{W * .05}" y="{H * .1}" font-family="monospace" font-size="34" fill="{ac}" opacity=".8">SYSTEM // IROKAI-0{v + 1}  SYNC {rnd.randint(60, 99)}.{rnd.randint(0, 9)}%</text>'
    return svg(c, defs)


def calma(v, rnd):
    tonos = [["#F6E7D8", "#E8C7B0", "#C99A8A", "#9C7A86", "#6E5D7A", "#463F5E"],
             ["#E3F1EE", "#BFDCD5", "#93C0B6", "#6E9E97", "#4D7A78", "#2F5555"],
             ["#1E2235", "#2C3352", "#3F4A72", "#5A6896", "#8191BA", "#B6C2DD"]]
    t = tonos[v % 3]
    defs = blur("b40", 40) + lin("cielo", [(0, t[0]), (1, t[1])])
    if v % 3 == 2: defs = blur("b40", 40) + lin("cielo", [(0, t[0]), (1, t[2])])
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>'
    c += f'<circle cx="{W * rnd.uniform(.25, .75):.0f}" cy="{H * .3}" r="140" fill="{"#FFF6EC" if v % 3 != 2 else "#E8ECFF"}" opacity=".9"/>'
    capas = t[2:] if v % 3 != 2 else t[1:5][::-1]
    for k, col in enumerate(capas):
        y0 = H * (.48 + k * .12)
        f = rnd.uniform(0, 6); d = f"M0,{H} L0,{y0:.0f} "
        for x in range(0, W + 41, 40):
            d += f"L{x},{y0 - 70 * math.sin(x / W * math.pi * rnd.uniform(1, 2.2) + f) - 20 * math.sin(x / 190 + f):.0f} "
        c += f'<path d="{d} L{W},{H} Z" fill="{col}"/>'
        c += f'<rect x="0" y="{y0 - 60:.0f}" width="{W}" height="80" fill="{t[0]}" opacity=".18" filter="url(#b40)"/>'
    return svg(c, defs)


def montana(v, rnd):
    tonos = [("#0E1A2B", "#33506E", "#9DB7CF", "#E9F1F7"), ("#2A1A1A", "#7A4A3A", "#E2A27A", "#FCE3C8"), ("#0B1410", "#244034", "#7FA58E", "#E3EFE6")]
    a, b, cc, nieve = tonos[v % 3]
    defs = lin("cielo", [(0, a), (.7, b), (1, cc)]) + blur("b30", 30)
    c = f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>' + estrellas(rnd, 80, H * .3, rmax=1.8)
    for k in range(6):
        t = k / 5
        col = f"#{int(int(cc[1:3], 16) * (1 - t) + int(a[1:3], 16) * t):02X}{int(int(cc[3:5], 16) * (1 - t) + int(a[3:5], 16) * t):02X}{int(int(cc[5:7], 16) * (1 - t) + int(a[5:7], 16) * t):02X}"
        c += cordillera(rnd, H * (.5 + k * .09), H * (.32 - k * .03), .06 if k < 2 else .03, col, 1, picos=rnd.uniform(3, 6))
        if k == 0:
            c += f'<g opacity=".5">' + cordillera(rnd, H * .44, H * .25, .07, nieve, .55, picos=4) + "</g>"
        c += f'<rect x="0" y="{H * (.5 + k * .09) - 40:.0f}" width="{W}" height="70" fill="{cc}" opacity=".12" filter="url(#b30)"/>'
    for _ in range(70):   # pines
        x = rnd.uniform(0, W); y = H * rnd.uniform(.9, 1.02); s = rnd.uniform(40, 110)
        c += f'<polygon points="{x:.0f},{y - s * 2:.0f} {x - s * .45:.0f},{y:.0f} {x + s * .45:.0f},{y:.0f}" fill="{a}"/>'
    return svg(c, defs)


def cachyos(v, rnd):
    cols = [("#0B1622", "#00AA84", "#01CCFF"), ("#111826", "#182545", "#82DCCC"), ("#06221E", "#007D6F", "#82DCCC")]
    a, b, cc = cols[v % 3]
    c = f'<rect width="{W}" height="{H}" fill="{a}"/>'
    paso = 160
    pts = {}
    for i in range(-1, W // paso + 2):
        for j in range(-1, H // paso + 2):
            pts[i, j] = (i * paso + rnd.uniform(-50, 50), j * paso + rnd.uniform(-50, 50))
    def mezcla(t):
        t = max(0, min(1, t))
        h1, h2 = (b, cc) if t > .5 else (a, b)
        tt = (t - .5) * 2 if t > .5 else t * 2
        return "#" + "".join(f"{int(int(h1[k:k + 2], 16) * (1 - tt) + int(h2[k:k + 2], 16) * tt):02X}" for k in (1, 3, 5))
    for (i, j), p0 in pts.items():
        if (i + 1, j + 1) not in pts: continue
        p1, p2, p3 = pts[i + 1, j], pts[i, j + 1], pts[i + 1, j + 1]
        for tri in ((p0, p1, p3), (p0, p2, p3)):
            cx_ = sum(p[0] for p in tri) / 3; cy_ = sum(p[1] for p in tri) / 3
            t = (cx_ / W) * .7 + (1 - cy_ / H) * .3 + rnd.uniform(-.08, .08)
            c += f'<polygon points="{" ".join(f"{x:.0f},{y:.0f}" for x, y in tri)}" fill="{mezcla(t)}" stroke="{mezcla(t)}" stroke-width="1"/>'
    return svg(c)


def marca(v, rnd):
    """Brand wallpapers: a large 色界, IROKAI and the seal, in 5 colour combinations (no. 1 is the one a fresh install gets)."""
    # (background top, background bottom, stripe 1, stripe 2, kanji, letters, seal, extra)
    P = [("#0B0B0D", "#1A0B0D", "#C62828", "#8E1212", "#F3EEE4", "#F3EEE4", "#E53935", "brillo"),    # red (the logo's)
         ("#1B0F1A", "#3A1830", "#F48FB1", "#C2185B", "#FFF5F8", "#FFE3EC", "#EC407A", "petalos"),  # sakura
         ("#050B1A", "#0D1B3A", "#29B6F6", "#0D47A1", "#EAF6FF", "#CFE9FF", "#1E88E5", "estrellas"),# night
         ("#0A0A0A", "#14110A", "#C9A227", "#7A5C10", "#F5E7C0", "#E8D9A8", "#C9A227", "lineas"),   # gold
         ("#EFE8DA", "#E3D9C6", "#C62828", "#8E1212", "#151515", "#2A2A2A", "#151515", "papel")]    # paper and ink
    f1, f2, s1, s2, kc, lc, hc, extra = P[v % len(P)]
    cx, cy = W / 2, H * .47
    defs = (lin("bg", [(0, f1), (1, f2)]) + lin("franja", [(0, s2, 0), (.15, s1), (.85, s2), (1, s2, 0)], x2=1, y2=0)
            + rad("luz", [(0, s1, .22), (.6, s1, .06), (1, s1, 0)]) + blur("suave", 120))
    c = f'<rect width="{W}" height="{H}" fill="url(#bg)"/>'
    c += f'<ellipse cx="{cx}" cy="{cy}" rx="{W * .45}" ry="{H * .45}" fill="url(#luz)" filter="url(#suave)"/>'
    if extra == "estrellas":
        c += estrellas(rnd, 260, H, "#FFFFFF", 2.2)
    if extra == "petalos":
        for _ in range(70):
            x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(6, 16)
            c += (f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{r:.0f}" ry="{r * .6:.0f}" fill="{s1}" opacity="{rnd.uniform(.25, .7):.2f}" '
                  f'transform="rotate({rnd.uniform(0, 180):.0f} {x:.0f} {y:.0f})"/>')
    if extra == "lineas":
        for i in range(9):
            y = H * (.12 + i * .1)
            c += f'<line x1="0" y1="{y:.0f}" x2="{W}" y2="{y - H * .18:.0f}" stroke="{s1}" stroke-width="1.5" opacity=".18"/>'
    # diagonal stripe behind the kanji (as in the brand artwork)
    c += (f'<polygon points="0,{cy + H * .1:.0f} {W},{cy - H * .25:.0f} {W},{cy - H * .08:.0f} 0,{cy + H * .27:.0f}" '
          f'fill="url(#franja)" opacity="{.85 if extra != "papel" else .9}"/>')
    if extra == "papel":   # a brush stroke instead of a flat stripe: paper texture
        c += f'<rect width="{W}" height="{H}" filter="url(#papel)" opacity=".5"/>'
        defs += ruido("papel", .12, .55)
    t = H * .36
    c += (f'<text x="{cx}" y="{cy + t * .36:.0f}" font-family="{FUENTE_JP}" font-weight="900" font-size="{t:.0f}" fill="{kc}" '
          f'text-anchor="middle">色界</text>')
    c += hanko(cx + t * 1.12, cy + t * .05, t * .26, "色", hc)
    c += (f'<text x="{cx}" y="{cy + t * .95:.0f}" font-family="Noto Sans, sans-serif" font-weight="800" font-size="{t * .2:.0f}" '
          f'letter-spacing="{t * .07:.0f}" fill="{lc}" text-anchor="middle">IROKAI</text>')
    g, gd = grano(.04)
    return svg(c + g, defs + gd)


ESTILOS = {"japon": japon, "sakura": sakura, "shonen": shonen, "manga": manga, "anime": anime, "lofi": lofi,
           "retro": retro, "pixel": pixel, "mecha": mecha, "calma": calma, "montana": montana, "cachyos": cachyos, "irokai": marca}


def render(cat, v):
    rnd = random.Random(f"{cat}-{v}")
    carpeta = os.path.join(DEST, cat); os.makedirs(carpeta, exist_ok=True)
    out = os.path.join(carpeta, f"irokai-{cat}-{v + 1}.png")
    if os.path.exists(out):
        return out
    contenido = ESTILOS[cat](v, rnd)
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False, encoding="utf-8") as f:
        f.write(contenido); tmp = f.name
    try:
        if cat == "pixel":
            subprocess.run(["rsvg-convert", "-o", out + ".tmp.png", tmp], check=True)
            subprocess.run(["magick", out + ".tmp.png", "-filter", "point", "-resize", f"{W}x{H}!", out], check=True)
            os.remove(out + ".tmp.png")
        else:
            subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), "-o", out, tmp], check=True)
    finally:
        os.remove(tmp)
    return out


# ───────────────────────────── animated (seamless loops) ─────────────────────────────
AW, AH, FPS, SEG = 1920, 1080, 30, 8

def anim_retro(t, rnd):
    """Synthwave grid moving towards you."""
    hz = AH * .6
    c = (f'<rect width="{AW}" height="{AH}" fill="url(#cielo)"/>'
         f'<circle cx="{AW / 2}" cy="{hz - 80}" r="250" fill="url(#sol)"/>')
    for i in range(7):
        c += f'<rect x="{AW / 2 - 250}" y="{hz - 80 + i * 26:.0f}" width="500" height="{3 + i * 2.4:.1f}" fill="#5B0F5E"/>'
    c += f'<rect x="0" y="{hz}" width="{AW}" height="{AH - hz}" fill="#0A0014"/>'
    for i in range(-24, 25):
        c += f'<line x1="{AW / 2 + i * 30}" y1="{hz}" x2="{AW / 2 + i * 320}" y2="{AH}" stroke="#FF2A6D" stroke-width="2" opacity=".8"/>'
    for k in range(18):
        f = ((k + t) / 18)
        y = hz + (AH - hz) * f ** 2.4
        c += f'<line x1="0" y1="{y:.1f}" x2="{AW}" y2="{y:.1f}" stroke="#FF2A6D" stroke-width="{1 + f * 3:.1f}" opacity="{.3 + f * .6:.2f}"/>'
    defs = lin("cielo", [(0, "#120326"), (.75, "#5B0F5E"), (1, "#FF4F8B")]) + lin("sol", [(0, "#FFE66D"), (1, "#FF2A6D")])
    return svg(c + ESTRELLAS_FIJAS, defs, AW, AH)

def anim_sakura(t, rnd):
    """Petals falling in a loop over a night sky."""
    c = f'<rect width="{AW}" height="{AH}" fill="url(#cielo)"/>' + ESTRELLAS_FIJAS
    c += f'<circle cx="{AW * .78}" cy="{AH * .24}" r="110" fill="#FBEFE6"/>'
    for (x0, y0, s, vx, fase, col) in PETALOS:
        y = (y0 + t * (AH + 80)) % (AH + 80) - 40
        x = (x0 + vx * t * AW + 40 * math.sin(2 * math.pi * (t * 2 + fase))) % AW
        r = 360 * (t + fase)
        c += f'<path d="M0,0 C{s},{-s * .6} {s * 1.6},{s * .4} 0,{s * 1.4} C{-s * 1.6},{s * .4} {-s},{-s * .6} 0,0Z" fill="{col}" opacity=".85" transform="translate({x:.0f},{y:.0f}) rotate({r:.0f})"/>'
    return svg(c, lin("cielo", [(0, "#1C1626"), (.6, "#4B2E4F"), (1, "#C77C95")]), AW, AH)

def anim_lluvia(t, rnd):
    """Lo-fi city with rain and flickering lights."""
    c = f'<rect width="{AW}" height="{AH}" fill="url(#cielo)"/>' + ESTRELLAS_FIJAS + EDIFICIOS
    for (wx, wy, col, fase) in VENTANAS:
        on = .5 + .5 * math.sin(2 * math.pi * (t + fase))
        c += f'<rect x="{wx}" y="{wy}" width="9" height="14" fill="{col}" opacity="{.25 + .7 * on:.2f}"/>'
    for (x0, y0, l) in GOTAS:
        y = (y0 + t * 3 * (AH + 100)) % (AH + 100) - 50
        c += f'<line x1="{x0:.0f}" y1="{y:.0f}" x2="{x0 - 8:.0f}" y2="{y + l:.0f}" stroke="#CFE3FF" stroke-width="2" opacity=".35"/>'
    return svg(c, lin("cielo", [(0, "#0F1A2E"), (.7, "#27466B"), (1, "#6E8FB5")]), AW, AH)

def anim_mecha(t, rnd):
    """Spinning HUD."""
    cx, cy = AW / 2, AH / 2
    c = f'<rect width="{AW}" height="{AH}" fill="url(#fondo)"/>'
    for i, (r, gap, w, sentido) in enumerate([(330, 40, 4, 1), (280, 12, 9, -1), (230, 70, 3, 2), (400, 6, 6, -1)]):
        circ = 2 * math.pi * r
        c += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#7CFC00" stroke-width="{w}" stroke-dasharray="{circ / gap:.0f} {circ / gap * .4:.0f}" opacity=".7" transform="rotate({360 * t * sentido:.1f} {cx} {cy})"/>'
    barrido = 360 * t
    c += f'<path d="M{cx},{cy} L{cx + 450 * math.cos(math.radians(barrido)):.0f},{cy + 450 * math.sin(math.radians(barrido)):.0f}" stroke="#7CFC00" stroke-width="3" opacity=".8"/>'
    c += f'<text x="{cx}" y="{cy + 40}" font-family="{FUENTE_JP}" font-weight="900" font-size="110" fill="#F2F2F2" text-anchor="middle" opacity="{.6 + .4 * abs(math.sin(math.pi * 2 * t)):.2f}">起動</text>'
    return svg(c, rad("fondo", [(0, "#2A1150"), (1, "#140A24")], .5, .5, .8), AW, AH)

ANIMADOS = {"retro-rejilla": anim_retro, "sakura-noche": anim_sakura, "lofi-lluvia": anim_lluvia, "mecha-hud": anim_mecha}

def preparar_aleatorios():
    global ESTRELLAS_FIJAS, PETALOS, EDIFICIOS, VENTANAS, GOTAS
    rnd = random.Random(42)
    ESTRELLAS_FIJAS = "".join(f'<circle cx="{rnd.uniform(0, AW):.0f}" cy="{rnd.uniform(0, AH * .55):.0f}" r="{rnd.uniform(.6, 2):.1f}" fill="#fff" opacity="{rnd.uniform(.2, .8):.2f}"/>' for _ in range(120))
    PETALOS = [(rnd.uniform(0, AW), rnd.uniform(0, AH), rnd.uniform(7, 15), rnd.choice([-.05, .05, .1]), rnd.random(), rnd.choice(["#F7C6D4", "#EFA3BA", "#FFE3EC"])) for _ in range(70)]
    EDIFICIOS, VENTANAS = "", []
    x = 0
    while x < AW:
        w = rnd.uniform(70, 170); h = rnd.uniform(AH * .2, AH * .6)
        EDIFICIOS += f'<rect x="{x:.0f}" y="{AH - h:.0f}" width="{w:.0f}" height="{h:.0f}" fill="#0B1220"/>'
        for wy in range(int(AH - h + 16), AH - 16, 26):
            for wx in range(int(x + 10), int(x + w - 10), 20):
                if rnd.random() < .28:
                    VENTANAS.append((wx, wy, rnd.choice(["#FFD39A", "#FFB3C7", "#9AD8FF"]), rnd.random()))
        x += w + rnd.uniform(3, 14)
    GOTAS = [(rnd.uniform(0, AW), rnd.uniform(0, AH), rnd.uniform(20, 50)) for _ in range(220)]

def codec():
    """x264, or VP9 where ffmpeg comes without it (Fedora)."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True)
    if r.stdout and "libx264" not in r.stdout:
        return ["-c:v", "libvpx-vp9", "-crf", "30", "-b:v", "0", "-deadline", "good", "-cpu-used", "4", "-row-mt", "1"]
    return ["-c:v", "libx264", "-crf", "23", "-preset", "medium"]

def render_animado(nombre):
    dest = os.path.join(DEST, "animados"); os.makedirs(dest, exist_ok=True)
    out = os.path.join(dest, f"irokai-{nombre}.mp4")
    if os.path.exists(out) or not shutil.which("ffmpeg"):
        return out
    n = FPS * SEG
    tmpd = tempfile.mkdtemp(prefix="irokai-anim-")
    def frame(i):
        s = ANIMADOS[nombre](i / n, None)
        p = os.path.join(tmpd, f"{i:05d}.svg"); open(p, "w", encoding="utf-8").write(s)
        subprocess.run(["rsvg-convert", "-o", os.path.join(tmpd, f"{i:05d}.png"), p], check=True); os.remove(p)
    with cf.ThreadPoolExecutor(HILOS) as ex:
        list(ex.map(frame, range(n)))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(FPS), "-i", os.path.join(tmpd, "%05d.png"),
                    *codec(), "-pix_fmt", "yuv420p", "-movflags", "+faststart", out], check=True)
    shutil.rmtree(tmpd, ignore_errors=True)
    return out


# half the cores and low priority: the desktop stays smooth while they render (with all cores it hit 100 %)
HILOS = max(2, (os.cpu_count() or 4) // 2)

if __name__ == "__main__":
    os.nice(10)
    cats = [SOLO] if SOLO else list(ESTILOS)
    VARIANTES = {"shonen": 6, "anime": 3, "irokai": 5}
    trabajos = [(c, v) for c in cats if c in ESTILOS for v in range(1 if RAPIDO else VARIANTES.get(c, 3))]
    with cf.ProcessPoolExecutor(HILOS) as ex:
        for r in ex.map(render, *zip(*trabajos)):
            print("  ✓", os.path.relpath(r, DEST))
    if "--sin-animados" not in ARGS and (not SOLO or SOLO == "animados"):
        preparar_aleatorios()
        for nombre in ANIMADOS:
            print("  ✓", os.path.relpath(render_animado(nombre), DEST))
