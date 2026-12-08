#!/usr/bin/env python3
"""Bienvenida de la terminal (fastfetch) personalizada para el fondo actual.
Uso: bienvenida.py <imagen> <kanji> <estética> <nombre del fondo> <paleta.json> <carpeta fastfetch>
Crea en <carpeta>:
  · logo.png    miniatura redondeada del fondo con el sello (kanji) de la estética, en el color del fondo
  · config.jsonc  colores reales de la paleta del fondo (etiquetas, títulos, marco y barras)
Se ejecuta una vez por cambio de fondo y en segundo plano: abrir la terminal no cuesta nada extra.
Después avisa a fish (variable universal irokai_bienvenida): las terminales sin usar se redibujan solas."""
import json, os, subprocess, sys

img, kanji, estetica, fondo, paleta, dest = sys.argv[1:7]
try:
    p = json.load(open(paleta))
    p = p.get("colors", p)
except Exception:
    p = {}
def col(k, otro="#7e9cd8"):
    v = p.get(k, otro)
    return v.get("dark", otro) if isinstance(v, dict) else v
primario, secundario, terciario = col("primary"), col("secondary", "#9fb0c8"), col("tertiary", "#c8a0d8")
sobre, contorno = col("on_primary", "#111111"), col("outline", "#6c7086")

def ansi(h):  # «#rrggbb» → código ANSI de color real para fastfetch
    h = h.lstrip("#")
    return "38;2;%d;%d;%d" % tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# ── logo: miniatura del fondo (cuadrada, esquinas redondeadas) + sello del kanji abajo a la derecha ──
L, R, S = 240, 34, 92        # lado, radio de las esquinas, lado del sello
tmp = os.path.join(dest, ".logo.tmp.png")
# Noto Serif CJK (si ya está) o Source Han Serif JP (la misma letra, solo japonés): fontconfig elige la que haya
fuente = subprocess.run(["fc-match", "-f", "%{file}", "Noto Serif CJK JP,Source Han Serif JP:weight=black"],
                        capture_output=True, text=True).stdout.strip() or "Noto-Serif-CJK-JP-Black"
cmd = ["magick", "-define", "jpeg:size=480x480", img + "[0]", "-auto-orient", "-thumbnail", f"{L}x{L}^",
       "-gravity", "center", "-extent", f"{L}x{L}",
       # degradado oscuro abajo para que el sello destaque
       "(", "-size", f"{L}x{L}", "gradient:none-rgba(0,0,0,0.55)", ")", "-composite",
       # esquinas redondeadas
       "(", "-size", f"{L}x{L}", "xc:none", "-fill", "white", "-draw", f"roundrectangle 0,0 {L-1},{L-1} {R},{R}", ")",
       "-compose", "DstIn", "-composite", "-compose", "Over",
       # sello
       "(", "-size", f"{S}x{S}", "xc:none", "-fill", primario, "-draw", f"roundrectangle 0,0 {S-1},{S-1} 18,18",
       "-fill", sobre, "-font", fuente, "-pointsize", str(int(S * 0.62)), "-gravity", "center", "-annotate", "+0+3", kanji, ")",
       "-gravity", "southeast", "-geometry", "+12+12", "-composite", "-strip", tmp]
if subprocess.run(cmd, capture_output=True).returncode == 0:
    os.replace(tmp, os.path.join(dest, "logo.png"))

# ── configuración: mismo contenido, colores del fondo ──
# Legibilidad garantizada: cada color se aclara (u oscurece, en modo claro) hasta tener contraste suficiente
# con el fondo de la terminal. Ningún fondo de pantalla puede dejar el texto invisible.
fondo_term = col("terminal_background", col("surface", "#141414"))
def lum(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
def contraste(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True); return (la + 0.05) / (lb + 0.05)
def legible(h, minimo):
    oscuro = contraste("#ffffff", fondo_term) >= contraste("#000000", fondo_term); meta = (255, 255, 255) if oscuro else (0, 0, 0)   # el que más contrasta (antes umbral 0,4: mal con grises medios)
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    for paso in range(21):            # mezcla progresiva hacia blanco (o negro) hasta llegar al mínimo
        t = paso / 20; x = "#%02x%02x%02x" % tuple(round(v + (m - v) * t) for v, m in zip(c, meta))
        if contraste(x, fondo_term) >= minimo: return x
    return "#ffffff" if oscuro else "#000000"
primario, secundario, contorno = legible(primario, 4.5), legible(secundario, 4.5), legible(contorno, 3.0)
K, T, M = ansi(primario), ansi(secundario), ansi(contorno)
def linea(texto):
    return {"type": "custom", "format": "{#" + M + "}" + texto}
def mod(tipo, icono, etiqueta, **extra):
    return {"type": tipo, "key": f"│ {icono}  {etiqueta}", **extra}
conf = {
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {"type": "kitty-direct", "source": os.path.join(dest, "logo.png"), "width": 14, "height": 6,
             "padding": {"top": 2, "left": 3, "right": 3}},
    "display": {
        "separator": "", "key": {"width": 17},
        "color": {"keys": K, "title": T, "separator": M},
        "bar": {"char": {"elapsed": "━", "total": "─"}, "border": {"left": "", "right": ""}, "width": 10,
                "color": {"elapsed": K, "total": M}},   # discreta: lleno en el color del fondo, resto fino como el marco
        "percent": {"type": ["bar"]},
    },
    "modules": [
        "break",
        {"type": "title", "format": "{#1;" + T + "}おかえり{#0}  {user-name}{#" + M + "}@{host-name}"},
        {"type": "custom", "format": "{#" + K + "}" + kanji + "{#0}  " + estetica + "{#" + M + "}  ·  " + fondo},
        linea("╭─ システム ───────────────────────"),
        mod("os", "", "sistema", format="{pretty-name}"),
        mod("kernel", "", "kernel", format="{release}"),
        mod("wm", "", "escritorio", format="{pretty-name} {version}"),
        mod("packages", "", "paquetes", format="{all}"),
        linea("├─ ハード ─────────────────────────"),
        mod("cpu", "", "cpu", format="{name}"),
        mod("gpu", "", "gpu", format="{name}"),
        mod("memory", "", "ram", format="{used>9} / {total<9}  {percentage-bar}"),
        mod("disk", "", "disco", folders="/", format="{size-used>9} / {size-total<9}  {size-percentage-bar}"),
        linea("├─ セッション ─────────────────────"),
        mod("shell", "", "shell", format="{pretty-name} {version}"),
        mod("terminal", "", "terminal", format="{pretty-name} {version}"),
        mod("uptime", "", "encendido", format="{?days}{days} d {?}{hours} h {minutes} min"),
        linea("╰────────────────────────────────────"),
        {"type": "colors", "symbol": "circle", "paddingLeft": 3},
    ],
}
t = os.path.join(dest, ".config.tmp")
json.dump(conf, open(t, "w"), ensure_ascii=False, indent=1)
os.replace(t, os.path.join(dest, "config.jsonc"))

# aviso a las terminales abiertas (fish): las que no se han usado todavía vuelven a dibujar la bienvenida
subprocess.run(["fish", "-c", "set -U irokai_bienvenida (date +%s%N)"], capture_output=True)
